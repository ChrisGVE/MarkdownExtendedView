// ClassParser+Statements.swift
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
/// A statement such as `Animal "1" <|-- "many" Dog : inherits`.
struct ClassRelation {
    var left: ScalarText
    var right: ScalarText
    private var label: String?
    private var leftMultiplicity: String?
    private var rightMultiplicity: String?
    private var line: String

    /// The lines between two classes, in the order they are looked for. A line that
    /// contains another one comes first.
    private static let lines = [
        "<|..", "..|>", "<|--", "--|>", "*--", "--*", "o--", "--o", "<..", "..>", "<--", "-->",
        "..", "--",
    ]

    /// Read `text`. `nil` when it has no line with something on both sides.
    init?(_ text: ScalarText) {
        for line in Self.lines {
            guard let (before, after) = text.splitOnce(line) else { continue }
            let left = before.trimmed()
            let right = after.trimmed()
            if left.isEmpty || right.isEmpty { continue }
            let (target, label) = right.splitLabel()
            self.label = label
            self.line = line
            (self.left, leftMultiplicity) = Self.splitTrailingMultiplicity(left)
            (self.right, rightMultiplicity) = Self.splitLeadingMultiplicity(target)
            return
        }
        return nil
    }

    /// Read `Animal "1"`. The multiplicity must not be empty, nor stand alone.
    private static func splitTrailingMultiplicity(
        _ text: ScalarText
    ) -> (name: ScalarText, multiplicity: String?) {
        guard let quote = text.last, quote == "\"" || quote == "'",
              let open = text.dropLast().lastIndex(of: quote)
        else { return (text, nil) }
        let name = text[..<open].trimmed()
        let multiplicity = text[(open + 1)...].dropLast()
        return name.isEmpty || multiplicity.isEmpty ? (text, nil) : (name, multiplicity.string)
    }

    /// Read `"many" Dog`. The multiplicity must not be empty, nor stand alone.
    private static func splitLeadingMultiplicity(
        _ text: ScalarText
    ) -> (name: ScalarText, multiplicity: String?) {
        guard let quote = text.first, quote == "\"" || quote == "'",
              let close = text.dropFirst().firstIndex(of: quote)
        else { return (text, nil) }
        let name = text[(close + 1)...].trimmed()
        let multiplicity = text[..<close].dropFirst()
        return name.isEmpty || multiplicity.isEmpty ? (text, nil) : (name, multiplicity.string)
    }

    /// The edge from the class on the left to the one on the right.
    func edge(from: String, to: String) -> Edge {
        let hasTail = line.hasPrefix("<")
        let hasHead = line.hasSuffix(">")
        let arrowhead: EdgeArrowhead = line.contains("|") ? .openTriangle : .classDependency
        return Edge(
            from: from, to: to, label: label,
            startLabel: leftMultiplicity, endLabel: rightMultiplicity,
            directed: hasTail || hasHead, arrowStart: hasTail, arrowEnd: hasHead,
            arrowStartKind: hasTail ? arrowhead : nil, arrowEndKind: hasHead ? arrowhead : nil,
            startDecoration: Self.decoration(line.first), endDecoration: Self.decoration(line.last),
            style: line.contains("..") ? .dotted : .solid
        )
    }

    private static func decoration(_ mark: Character?) -> EdgeDecoration? {
        switch mark {
        case "*": return .diamondFilled
        case "o": return .diamond
        default: return nil
        }
    }
}

/// A statement such as `class "A label" as Animal { +eat() }`.
struct ClassDeclaration {
    var id: String
    var label: String?
    /// The members on the line of the declaration, separated by `;`.
    var body: ScalarText = []
    /// Whether the members are on the lines that follow. Anything after the `{` on
    /// the line of the declaration is then ignored.
    var isOpen = false

    /// Read `line`. `nil` when it does not start with `class`.
    init?(_ line: ScalarText) {
        guard line.hasPrefix("class ") else { return nil }
        var name = line.droppingAll(prefix: "class ").trimmed()
        if let (before, after) = name.splitOnce("{") {
            name = before.trimmed()
            if let close = after.firstIndex(of: "}") {
                body = after[..<close]
            } else {
                isOpen = true
            }
        }
        if let (before, after) = name.splitAtAs(), !after.trimmed().isEmpty {
            id = after.trimmed().string
            label = NodeToken.removingQuotes(from: before)
        } else {
            id = NodeToken.removingQuotes(from: name)
            if name.first == "\"" && name.last == "\"" { label = id }
        }
    }
}
