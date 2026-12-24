// EntityLabel.swift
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

/// The name and the attributes of an entity, read from the lines of its label.
struct EntityLabel: Equatable {
    enum Key: String {
        case primary = "PK"
        case foreign = "FK"
        case unique = "UK"
    }

    struct Attribute: Equatable {
        /// Everything after the type, comments included.
        var name: String
        /// The first word, or nothing when the name stands alone.
        var dataType: String
        var keys: [Key]
    }

    private(set) var title: String
    private(set) var attributes: [Attribute] = []

    /// Read a label whose first divider parts the name from the attributes.
    ///
    /// Of a name with several lines, the last one that is not blank counts. The Rust
    /// renderer does the same. Stops early when the task is cancelled.
    init(lines: [String]) {
        title = String(FloatText.trimmed((lines.first ?? "")[...]))
        var isInBody = false
        for line in lines.dropFirst() {
            if Task.isCancelled { break }
            if SVGTextWriter.isDivider(line) {
                isInBody = true
            } else if isInBody {
                if let attribute = Self.attribute(in: line) { attributes.append(attribute) }
            } else {
                let name = FloatText.trimmed(line[...])
                if !name.isEmpty { title = String(name) }
            }
        }
    }

    /// Read `type name PK, FK "comment"`. The keys may stand anywhere, in upper or
    /// lower case. A line with nothing but keys is no attribute.
    private static func attribute(in line: String) -> Attribute? {
        var keys: [Key] = []
        var parts: [String] = []
        for word in ScalarText(line).words() {
            let found = Self.keys(in: word)
            keys += found
            if found.isEmpty { parts.append(word.string) }
        }
        guard let first = parts.first else { return nil }
        guard parts.count > 1 else { return Attribute(name: first, dataType: "", keys: keys) }
        return Attribute(name: parts.dropFirst().joined(separator: " "), dataType: first, keys: keys)
    }

    /// The keys that `word` names, alone or in a list such as `PK,FK`. Other names in
    /// the list are dropped.
    private static func keys(in word: ScalarText) -> [Key] {
        func isSeparator(_ scalar: Unicode.Scalar) -> Bool { scalar == "," || scalar == ";" }
        guard let last = word.lastIndex(where: { !isSeparator($0) }) else { return [] }
        return word[...last].drop(while: isSeparator)
            .pieces { $0 == "," }
            .compactMap { Key(rawValue: $0.string.asciiUppercased()) }
    }
}
