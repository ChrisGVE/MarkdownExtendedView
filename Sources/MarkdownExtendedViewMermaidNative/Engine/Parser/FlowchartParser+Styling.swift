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

extension FlowchartParser {
    /// Read a `classDef`, `class`, `style` or `linkStyle` statement.
    ///
    /// - Returns: whether the statement is one of them, even an incomplete one.
    mutating func readStyling(_ statement: ScalarText) throws -> Bool {
        if statement.hasPrefix("classDef") {
            defineClass(statement)
        } else if statement.hasPrefix("class ") {
            try assignClasses(statement)
        } else if statement.hasPrefix("style ") {
            styleNodes(statement)
        } else if statement.hasPrefix("linkStyle") {
            styleEdges(statement)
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

    /// Read `class A,B first,second`. The ids may name nodes or subgraphs.
    private mutating func assignClasses(_ statement: ScalarText) throws {
        let words = statement.words()
        guard words.count >= 3, let last = words.last else { return }
        let classes = Self.names(in: last)
        let ids = Self.names(in: ScalarText(words[1..<(words.count - 1)].joined(separator: [" "])))
        for id in ids where !classes.isEmpty {
            try expand(by: classes.count)
            graph.nodeClasses[id, default: []].append(contentsOf: classes)
            graph.subgraphClasses[id, default: []].append(contentsOf: classes)
        }
    }

    /// Read `style A,B fill:#f00`. The ids may name nodes or subgraphs.
    private mutating func styleNodes(_ statement: ScalarText) {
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

    /// The names of a list separated by commas, trimmed, without the empty ones.
    private static func names(in list: ScalarText) -> [String] {
        list.pieces { $0 == "," }.map { $0.trimmed() }.filter { !$0.isEmpty }.map(\.string)
    }
}

// MARK: - Declarations

extension NodeStyle {
    /// Read `fill:#f00,stroke-width:2px`. Unknown properties are ignored, and an
    /// unreadable width counts as none.
    init(declarations: ScalarText) {
        self.init()
        for (property, value) in StyleDeclarations.read(declarations) {
            switch property {
            case "fill": fill = value.string
            case "stroke": stroke = value.string
            case "stroke-width": strokeWidth = StyleDeclarations.width(value)
            case "stroke-dasharray": strokeDasharray = value.string
            case "color": textColor = value.string
            default: break
            }
        }
    }
}

extension EdgeStyleOverride {
    /// Read `stroke:#f00,stroke-width:2px`. Unknown properties are ignored, and an
    /// unreadable width counts as none.
    init(declarations: ScalarText) {
        self.init()
        for (property, value) in StyleDeclarations.read(declarations) {
            switch property {
            case "stroke": stroke = value.string
            case "stroke-width": strokeWidth = StyleDeclarations.width(value)
            case "stroke-dasharray": dasharray = value.string
            case "color": labelColor = value.string
            default: break
            }
        }
    }
}

private enum StyleDeclarations {
    /// The `property:value` pairs of a list separated by commas. A pair without a
    /// property or without a value is left out.
    static func read(_ text: ScalarText) -> [(property: String, value: ScalarText)] {
        text.pieces { $0 == "," }.compactMap { declaration in
            guard let (property, value) = declaration.splitOnce(":") else { return nil }
            let name = property.trimmed()
            let trimmed = value.trimmed()
            return name.isEmpty || trimmed.isEmpty ? nil : (name.string, trimmed)
        }
    }

    static func width(_ value: ScalarText) -> Float? {
        NumberSyntax.float(value.trimmedEnd(of: "px"))
    }
}
