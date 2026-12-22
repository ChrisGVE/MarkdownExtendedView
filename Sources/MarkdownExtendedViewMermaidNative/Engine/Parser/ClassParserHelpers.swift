// ClassParserHelpers.swift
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
// What the parsers of class, state and entity-relationship diagrams share.

/// Things a source mentions by name, numbered in the order of their first mention.
///
/// A parser looks a name up once in the statement that contains it and uses the
/// number from then on. Looking the name up again for every line of a long class
/// body would take quadratic time when the name is long as well.
struct NamedEntries<Entry> {
    private var numbers: [String: Int] = [:]
    private(set) var names: [String] = []
    private var entries: [Entry] = []

    var indices: Range<Int> { names.indices }

    /// The number of `name`, which gets `newEntry` when it is not known yet.
    mutating func number(of name: String, newEntry: @autoclosure () -> Entry) -> Int {
        if let number = numbers[name] { return number }
        numbers[name] = names.count
        names.append(name)
        entries.append(newEntry())
        return names.count - 1
    }

    subscript(number: Int) -> Entry {
        get { entries[number] }
        _modify { yield &entries[number] }
    }
}

extension Graph {
    /// Add `newNodes` to a graph without nodes, in the order of their first mention.
    mutating func addNodes(_ newNodes: [Node]) {
        for (position, node) in newNodes.enumerated() { nodeOrder[node.id] = position }
        // Inserted in the order of the map, each one goes to its end. Any other
        // order would move the nodes after it, every time.
        for node in newNodes.sorted(by: { String.isOrderedBefore($0.id, $1.id) }) {
            nodes[node.id] = node
        }
    }
}

extension Direction {
    /// Read `direction LR`.
    init?(statement: ScalarText) {
        guard statement.hasPrefix("direction") else { return nil }
        let words = statement.words()
        guard words.count == 2, words[0].equals("direction") else { return nil }
        self.init(token: words[1].string)
    }
}

extension ArraySlice where Element == Unicode.Scalar {
    /// Whether the text starts with `prefix`, ignoring ASCII case. `prefix` is
    /// lower-case ASCII.
    func hasPrefixIgnoringASCIICase(_ prefix: String) -> Bool {
        self.prefix(prefix.utf8.count).equalsIgnoringASCIICase(prefix)
    }

    /// The text before and after the first ` as `, ignoring ASCII case.
    func splitAtAs() -> (before: ScalarText, after: ScalarText)? {
        guard let range = asciiLowercased().firstRange(of: " as ") else { return nil }
        // The lower-cased copy counts from 0.
        return (prefix(range.lowerBound), dropFirst(range.upperBound))
    }

    /// The text without any repetition of `prefix` at its start.
    func droppingAll(prefix: String) -> ScalarText {
        var rest = self
        while let shorter = rest.dropping(prefix: prefix) { rest = shorter }
        return rest
    }

    /// Read `target : label`. An empty label counts as none.
    func splitLabel() -> (target: ScalarText, label: String?) {
        guard let (target, after) = splitOnce(":") else { return (trimmed(), nil) }
        let label = after.trimmed()
        return (target.trimmed(), label.isEmpty ? nil : label.string)
    }
}
