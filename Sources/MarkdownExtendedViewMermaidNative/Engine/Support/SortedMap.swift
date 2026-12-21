// SortedMap.swift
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

/// A key type with a fixed total order, used by `SortedMap`.
protocol SortedMapKey: Hashable {
    /// Whether `lhs` comes before `rhs` when a map is iterated.
    static func isOrderedBefore(_ lhs: Self, _ rhs: Self) -> Bool
}

extension String: SortedMapKey {
    /// Order strings by their UTF-8 bytes. The `<` operator of `String` orders
    /// some non-ASCII text differently, so it must not be used in its place.
    static func isOrderedBefore(_ lhs: String, _ rhs: String) -> Bool {
        lhs.utf8.lexicographicallyPrecedes(rhs.utf8)
    }
}

extension Int: SortedMapKey {
    static func isOrderedBefore(_ lhs: Int, _ rhs: Int) -> Bool {
        lhs < rhs
    }
}

/// A map that is iterated in key order.
///
/// Layout results depend on the order in which nodes are visited, and a
/// `Dictionary` gives no order at all. This type looks a key up as fast as a
/// `Dictionary` and always iterates in the same, sorted order.
///
/// Two strings that Swift considers equal, such as a composed and a decomposed
/// "é", are one key.
struct SortedMap<Key: SortedMapKey, Value> {
    /// The keys, in order.
    private(set) var keys: [Key] = []
    private var storage: [Key: Value] = [:]

    init() {}

    var count: Int { keys.count }

    var isEmpty: Bool { keys.isEmpty }

    /// The values, in key order.
    var values: [Value] { keys.compactMap { storage[$0] } }

    /// Read, insert, replace or, by assigning `nil`, remove the value of `key`.
    subscript(key: Key) -> Value? {
        get { storage[key] }
        set {
            guard let newValue else {
                removeValue(forKey: key)
                return
            }
            if storage.updateValue(newValue, forKey: key) == nil {
                keys.insert(key, at: insertionIndex(for: key))
            }
        }
    }

    func contains(_ key: Key) -> Bool {
        storage[key] != nil
    }

    /// Remove `key` and return the value it had.
    @discardableResult
    mutating func removeValue(forKey key: Key) -> Value? {
        guard let removed = storage.removeValue(forKey: key) else { return nil }
        // Search by equality: the stored key may be spelled with other bytes.
        if let index = keys.firstIndex(of: key) {
            keys.remove(at: index)
        }
        return removed
    }

    /// Change every value in place, in key order.
    mutating func updateValues(_ body: (Key, inout Value) throws -> Void) rethrows {
        for key in keys {
            guard var value = storage[key] else { continue }
            try body(key, &value)
            storage[key] = value
        }
    }

    /// Index of the first key not ordered before `key`, found by bisection.
    private func insertionIndex(for key: Key) -> Int {
        var low = 0
        var high = keys.count
        while low < high {
            let middle = low + (high - low) / 2
            if Key.isOrderedBefore(keys[middle], key) {
                low = middle + 1
            } else {
                high = middle
            }
        }
        return low
    }
}

extension SortedMap: Sequence {
    struct Iterator: IteratorProtocol {
        fileprivate var keys: IndexingIterator<[Key]>
        fileprivate let storage: [Key: Value]

        mutating func next() -> (key: Key, value: Value)? {
            guard let key = keys.next(), let value = storage[key] else { return nil }
            return (key, value)
        }
    }

    func makeIterator() -> Iterator {
        Iterator(keys: keys.makeIterator(), storage: storage)
    }
}

extension SortedMap: Equatable where Value: Equatable {}
extension SortedMap: Sendable where Key: Sendable, Value: Sendable {}
