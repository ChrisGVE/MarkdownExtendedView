// FlowchartParser+Styling.swift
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

extension FlowchartParser: StylingParser {
    /// Read a `classDef`, `class`, `style` or `linkStyle` statement.
    ///
    /// - Returns: whether the statement is one of them, even an incomplete one.
    mutating func readStyling(_ statement: ScalarText) throws -> Bool {
        if try readSharedStyling(statement) { return true }
        guard statement.hasPrefix("linkStyle") else { return false }
        styleEdges(statement)
        return true
    }

    mutating func addClasses(_ classes: [String], to name: String) {
        graph.nodeClasses[name, default: []].append(contentsOf: classes)
    }

    /// Read `linkStyle 0,1 stroke:#f00` or `linkStyle default stroke:#f00`.
    private mutating func styleEdges(_ statement: ScalarText) {
        let words = statement.words().dropFirst()
        guard words.count >= 2, let first = words.firstIndex(where: { $0.contains(":") }) else {
            return
        }
        let style = EdgeStyleOverride(
            declarations: ScalarText(words[first...].joined(separator: [" "]))
        )
        let selectors = words[..<first]
        if selectors.count == 1 && selectors.first?.equals("default") == true {
            graph.edgeStyleDefault = style
            return
        }
        for index in selectors.flatMap({ $0.pieces { $0 == "," } }).compactMap(NumberSyntax.index) {
            graph.edgeStyles[index] = style
        }
    }
}
