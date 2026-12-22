// MermaidCacheEvictionTests.swift
// MarkdownExtendedView
//
// Copyright 2025 Christian C. Berclaz
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// Order of eviction, capacity limits, key collisions and concurrent use.
final class MermaidCacheEvictionTests: XCTestCase {

    // MARK: Helpers

    private func key(_ source: String) -> MermaidCacheKey {
        MermaidCacheKey(source: source, options: nil, format: .vectorSVG)
    }

    private func result(_ svg: String) -> MermaidRenderResult {
        .success(payload: .svg(svg), intrinsicSize: .zero)
    }

    /// The SVG text stored for `key`, or nil on a miss.
    private func svg(_ cache: MermaidRenderCache, _ key: MermaidCacheKey) -> String? {
        guard case let .success(.svg(text), _) = cache.get(key) else { return nil }
        return text
    }

    /// A store that holds each name as its own value, stored in the given order.
    private func makeStore(capacity: Int, _ names: [String]) -> LeastRecentlyUsedStore<String, String> {
        var store = LeastRecentlyUsedStore<String, String>(capacity: capacity)
        for name in names { store.store(name, for: name) }
        return store
    }

    /// The names still present after `extra` new entries. Works on a copy, so that
    /// looking does not change the order of use in `store`.
    private func survivors(
        of names: [String],
        in store: LeastRecentlyUsedStore<String, String>,
        afterAdding extra: Int
    ) -> [String] {
        var copy = store
        for index in 0..<extra { copy.store("", for: "extra \(index)") }
        return names.filter { copy.value(for: $0) != nil }
    }

    // MARK: Order

    func testEntriesAreEvictedInOrderOfInsertion() {
        let names = ["a", "b", "c", "d"]
        let store = makeStore(capacity: 4, names)
        XCTAssertEqual(survivors(of: names, in: store, afterAdding: 0), ["a", "b", "c", "d"])
        XCTAssertEqual(survivors(of: names, in: store, afterAdding: 1), ["b", "c", "d"])
        XCTAssertEqual(survivors(of: names, in: store, afterAdding: 2), ["c", "d"])
        XCTAssertEqual(survivors(of: names, in: store, afterAdding: 3), ["d"])
        XCTAssertEqual(survivors(of: names, in: store, afterAdding: 4), [])
    }

    func testReadingRefreshesTheOldestAMiddleAndTheNewestEntry() {
        let names = ["a", "b", "c", "d"]
        let lastTwoAfterReading = ["a": ["a", "d"], "b": ["b", "d"], "d": ["c", "d"]]
        for (name, expected) in lastTwoAfterReading {
            var store = makeStore(capacity: 4, names)
            XCTAssertEqual(store.value(for: name), name)
            XCTAssertEqual(survivors(of: names, in: store, afterAdding: 2), expected, "after reading \(name)")
        }
    }

    func testReplacingKeepsTheCountRefreshesTheEntryAndReturnsTheNewValue() {
        var store = makeStore(capacity: 3, ["a", "b", "c"])
        store.store("new", for: "a")
        XCTAssertEqual(store.count, 3)
        XCTAssertEqual(survivors(of: ["a", "b", "c"], in: store, afterAdding: 2), ["a"])
        XCTAssertEqual(store.value(for: "a"), "new")
    }

    func testAMissChangesNothing() {
        var store = makeStore(capacity: 2, ["a", "b"])
        XCTAssertNil(store.value(for: "absent"))
        XCTAssertEqual(store.count, 2)
        XCTAssertEqual(survivors(of: ["a", "b"], in: store, afterAdding: 1), ["b"])
    }

    /// Compares the store with a plain array kept in order of use, over a long
    /// mixed sequence of reads and writes.
    func testMatchesASimpleModel() {
        var generator = SystemRandomNumberGenerator()
        for capacity in 1...6 {
            var store = LeastRecentlyUsedStore<Int, Int>(capacity: capacity)
            var model: [(key: Int, value: Int)] = [] // least recently used first
            for step in 0..<5_000 {
                let key = Int.random(in: 0..<10, using: &generator)
                let known = model.firstIndex { $0.key == key }.map { model.remove(at: $0) }
                if Bool.random(using: &generator) {
                    XCTAssertEqual(store.value(for: key), known?.value)
                    if let known { model.append(known) }
                } else {
                    store.store(step, for: key)
                    if model.count == capacity { model.removeFirst() }
                    model.append((key, step))
                }
                XCTAssertEqual(store.count, model.count)
            }
        }
    }

    // MARK: Capacity

    func testCapacityOneHoldsTheLastEntry() {
        assertHoldsOnlyTheLastEntry(MermaidRenderCache(maxEntries: 1))
    }

    /// A capacity below 1 counts as 1.
    func testCapacityZeroOrLessHoldsTheLastEntry() {
        assertHoldsOnlyTheLastEntry(MermaidRenderCache(maxEntries: 0))
        assertHoldsOnlyTheLastEntry(MermaidRenderCache(maxEntries: -5))
    }

    private func assertHoldsOnlyTheLastEntry(_ cache: MermaidRenderCache, line: UInt = #line) {
        for name in ["a", "b", "c"] {
            cache.set(key(name), result(name))
            XCTAssertEqual(svg(cache, key(name)), name, line: line)
            XCTAssertEqual(cache.count, 1, line: line)
        }
        XCTAssertNil(cache.get(key("a")), line: line)
        XCTAssertNil(cache.get(key("b")), line: line)
        cache.set(key("c"), result("new"))
        XCTAssertEqual(svg(cache, key("c")), "new", line: line)
        XCTAssertEqual(cache.count, 1, line: line)
    }

    func testRemoveAllEmptiesTheCacheAndKeepsItsCapacity() {
        let cache = MermaidRenderCache(maxEntries: 2)
        for name in ["a", "b"] { cache.set(key(name), result(name)) }
        cache.removeAll()
        XCTAssertEqual(cache.count, 0)
        XCTAssertNil(cache.get(key("a")))
        for name in ["c", "d", "e"] { cache.set(key(name), result(name)) }
        XCTAssertEqual(cache.count, 2)
        XCTAssertNil(cache.get(key("c")))
        XCTAssertEqual(svg(cache, key("e")), "e")
    }

    // MARK: Keys

    func testSourcesWithEqualHashesKeepTheirOwnResults() {
        func colliding(_ source: String) -> MermaidCacheKey {
            MermaidCacheKey(source: source, options: nil, format: .vectorSVG, sourceHash: 42)
        }
        XCTAssertEqual(colliding("a").hashValue, colliding("b").hashValue)
        XCTAssertNotEqual(colliding("a"), colliding("b"))

        let cache = MermaidRenderCache(maxEntries: 2)
        cache.set(colliding("a"), result("a"))
        XCTAssertNil(cache.get(colliding("b")))
        cache.set(colliding("b"), result("b"))
        XCTAssertEqual(svg(cache, colliding("a")), "a")
        XCTAssertEqual(svg(cache, colliding("b")), "b")
        cache.set(colliding("c"), result("c"))
        XCTAssertNil(cache.get(colliding("a")))
        XCTAssertEqual(svg(cache, colliding("b")), "b")
        XCTAssertEqual(svg(cache, colliding("c")), "c")
    }

    func testEqualSourcesInSeparateStringsShareAnEntry() {
        let text = String(repeating: "A-->B\n", count: 4_000)
        let copy = String(decoding: Array(text.utf8), as: UTF8.self)
        let cache = MermaidRenderCache()
        cache.set(key(text), result("a"))
        XCTAssertEqual(svg(cache, key(copy)), "a")
    }

    /// A NaN is not equal to itself, so such a key could never be found again.
    func testAKeyWithANaNDoesNotFillTheCache() {
        let cache = MermaidRenderCache(maxEntries: 2)
        cache.set(key("a"), result("a"))
        let options = MermaidRenderOptions(nodeSpacing: .nan)
        for _ in 0..<10 {
            cache.set(MermaidCacheKey(source: "b", options: options, format: .vectorSVG), result("b"))
        }
        XCTAssertEqual(cache.count, 1)
        XCTAssertEqual(svg(cache, key("a")), "a")
    }

    // MARK: Memory

    private final class Token {}

    func testEvictedReplacedAndRemainingValuesAreFreed() {
        weak var evicted: Token?
        weak var replaced: Token?
        weak var remaining: Token?
        do {
            var store = LeastRecentlyUsedStore<Int, Token>(capacity: 2)
            autoreleasepool {
                let tokens = [Token(), Token(), Token()]
                (evicted, replaced, remaining) = (tokens[0], tokens[1], tokens[2])
                store.store(tokens[0], for: 0)
                store.store(tokens[1], for: 1)
                store.store(tokens[2], for: 2)
                store.store(Token(), for: 1)
            }
            XCTAssertNil(evicted)
            XCTAssertNil(replaced)
            XCTAssertNotNil(remaining)
            XCTAssertEqual(store.count, 2)
        }
        XCTAssertNil(remaining)
    }

    /// Freeing one entry per stack frame would overflow the 512 KB stack of a
    /// secondary thread long before the end of this list.
    func testALongListIsFreedOnASmallStack() {
        let done = expectation(description: "list freed")
        let thread = Thread {
            var store = LeastRecentlyUsedStore<Int, Token>(capacity: 200_000)
            for index in 0..<200_000 { store.store(Token(), for: index) }
            store = LeastRecentlyUsedStore(capacity: 1)
            XCTAssertEqual(store.count, 0)
            done.fulfill()
        }
        thread.stackSize = 512 * 1024
        thread.start()
        wait(for: [done], timeout: 60)
    }

    // MARK: Concurrency

    func testConcurrentUseReturnsOnlyMatchingResultsAndStaysBounded() async {
        let cache = MermaidRenderCache(maxEntries: 8)
        await withTaskGroup(of: Int.self) { group in
            for task in 0..<64 {
                group.addTask {
                    var mismatches = 0
                    for step in 0..<500 {
                        let name = "source \((task * 7 + step) % 24)"
                        let key = MermaidCacheKey(source: name, options: nil, format: .vectorSVG)
                        if case let .success(.svg(text), _) = cache.get(key) {
                            if text != name { mismatches += 1 }
                        } else {
                            cache.set(key, .success(payload: .svg(name), intrinsicSize: .zero))
                        }
                        if cache.count > 8 { mismatches += 1 }
                    }
                    return mismatches
                }
            }
            for await mismatches in group { XCTAssertEqual(mismatches, 0) }
        }

        // The order of use is still intact: eight new entries replace all others.
        let names = (0..<8).map { "new \($0)" }
        for name in names { cache.set(key(name), result(name)) }
        XCTAssertEqual(cache.count, 8)
        for name in names { XCTAssertEqual(svg(cache, key(name)), name) }
        for index in 0..<24 { XCTAssertNil(cache.get(key("source \(index)"))) }
    }
}
