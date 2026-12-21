// SortedMapTests.swift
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

final class SortedMapTests: XCTestCase {

    /// The expected order is that of a Rust `BTreeMap<String, _>` filled with the
    /// same keys.
    func testStringKeysIterateInUTF8Order() {
        let inserted = [
            "b", "B", "a10", "a2", "é", "e\u{301}x", "z", "\u{FF21}", "\u{1F600}", "", "流程", "a",
        ]
        var map = SortedMap<String, Int>()
        for (index, key) in inserted.enumerated() { map[key] = index }

        XCTAssertEqual(map.keys, [
            "", "B", "a", "a10", "a2", "b", "e\u{301}x", "z", "é", "流程", "\u{FF21}", "\u{1F600}",
        ])
        XCTAssertEqual(map.values, [9, 1, 11, 2, 3, 0, 5, 6, 4, 10, 7, 8])
        XCTAssertEqual(map.map(\.key), map.keys)
        XCTAssertEqual(map.map(\.value), map.values)
    }

    func testIntegerKeysIterateInNumericOrder() {
        var map = SortedMap<Int, String>()
        for key in [10, -1, 2] { map[key] = "\(key)" }
        XCTAssertEqual(map.keys, [-1, 2, 10])
    }

    func testReplacingAValueKeepsOneEntry() {
        var map = SortedMap<String, Int>()
        map["a"] = 1
        map["a"] = 2
        XCTAssertEqual(map.count, 1)
        XCTAssertEqual(map["a"], 2)
    }

    func testAValueCanBeChangedThroughTheSubscript() {
        var map = SortedMap<String, [Int]>()
        map["a"] = [1]
        map["a"]?.append(2)
        map["missing"]?.append(3)
        XCTAssertEqual(map["a"], [1, 2])
        XCTAssertEqual(map.keys, ["a"])
    }

    func testRemoval() {
        var map = SortedMap<String, Int>()
        for (index, key) in ["c", "a", "b"].enumerated() { map[key] = index }
        XCTAssertEqual(map.removeValue(forKey: "b"), 2)
        XCTAssertNil(map.removeValue(forKey: "b"))
        map["a"] = nil
        XCTAssertEqual(map.keys, ["c"])
        XCTAssertFalse(map.contains("a"))
        XCTAssertTrue(map.contains("c"))
        map["c"] = nil
        XCTAssertTrue(map.isEmpty)
    }

    func testEquivalentSpellingsAreOneKey() {
        var map = SortedMap<String, Int>()
        map["\u{E9}"] = 1
        map["f"] = 2
        map["e\u{301}"] = 3
        XCTAssertEqual(map.count, 2)
        map["e\u{301}"] = nil
        XCTAssertEqual(map.keys, ["f"])
    }

    func testUpdateValuesVisitsKeysInOrder() {
        var map = SortedMap<String, Int>()
        for key in ["c", "a", "b"] { map[key] = 1 }
        var visited: [String] = []
        map.updateValues { key, value in
            visited.append(key)
            value += visited.count
        }
        XCTAssertEqual(visited, ["a", "b", "c"])
        XCTAssertEqual(map.values, [2, 3, 4])
    }

    func testEqualityIgnoresInsertionOrder() {
        var first = SortedMap<String, Int>()
        first["a"] = 1
        first["b"] = 2
        var second = SortedMap<String, Int>()
        second["b"] = 2
        second["a"] = 1
        XCTAssertEqual(first, second)
        second["a"] = 3
        XCTAssertNotEqual(first, second)
    }
}
