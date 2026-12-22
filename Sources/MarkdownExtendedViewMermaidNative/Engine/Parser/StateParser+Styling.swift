// StateParser+Styling.swift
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
extension StateParser {
    /// Read a `classDef`, `class` or `style` statement.
    ///
    /// The statements are those of flowcharts. There is no `linkStyle`.
    ///
    /// - Returns: whether the statement is one of them, even an incomplete one.
    mutating func readStyling(_ statement: ScalarText) throws -> Bool {
        if statement.hasPrefix("classDef") {
            defineClass(statement)
        } else if statement.hasPrefix("class ") {
            try assignClasses(statement)
        } else if statement.hasPrefix("style ") {
            styleStates(statement)
        } else {
            return false
        }
        return true
    }

    /// Read `classDef name fill:#f00,stroke:#000`. Exactly one space may stand on
    /// each side of the name.
    private mutating func defineClass(_ statement: ScalarText) {
        let parts = statement.pieces(limit: 3, separatedBy: \.isSpace)
        guard parts.count == 3 else { return }
        let declarations = parts[2].trimmed()
        guard !parts[1].isEmpty, !declarations.isEmpty else { return }
        graph.classDefs[parts[1].string] = NodeStyle(declarations: declarations)
    }

    /// Read `class A,B first,second`. The names may be those of composite states.
    private mutating func assignClasses(_ statement: ScalarText) throws {
        let words = statement.words()
        guard words.count >= 3, let last = words.last else { return }
        let classes = Self.names(in: last)
        let ids = Self.names(in: ScalarText(words[1..<(words.count - 1)].joined(separator: [" "])))
        for id in ids where !classes.isEmpty {
            try expand(by: classes.count)
            addClasses(classes, to: id)
            graph.subgraphClasses[id, default: []].append(contentsOf: classes)
        }
    }

    /// Read `style A,B fill:#f00`. The names may be those of composite states.
    private mutating func styleStates(_ statement: ScalarText) {
        let parts = statement.pieces(limit: 3) { $0 == " " }
        guard parts.count == 3 else { return }
        let declarations = parts[2].trimmed()
        guard !declarations.isEmpty else { return }
        let style = NodeStyle(declarations: declarations)
        for id in Self.names(in: parts[1]) {
            graph.nodeStyles[id] = style
            graph.subgraphStyles[id] = style
        }
    }

    /// The names of a list separated by commas, trimmed, without the empty ones.
    private static func names(in list: ScalarText) -> [String] {
        list.pieces { $0 == "," }.map { $0.trimmed() }.filter { !$0.isEmpty }.map(\.string)
    }
}
