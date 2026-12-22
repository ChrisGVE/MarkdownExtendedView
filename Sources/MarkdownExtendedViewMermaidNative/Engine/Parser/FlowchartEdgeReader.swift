// FlowchartEdgeReader.swift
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

/// A statement in which arrows are looked for.
struct FlowchartStatement {
    /// The statement, with indices from 0.
    let text: ScalarText
    /// The statement with the content of its labels hidden, at the same indices.
    let masked: ScalarText
    /// The arrows outside labels.
    let arrows: [Range<Int>]

    init(_ statement: ScalarText) {
        text = Array(statement)[...]
        masked = BracketMask.mask(text)
        arrows = FlowchartEdgePatterns.arrows(in: masked)
    }

    /// Whether an arrow has nothing on one of its sides.
    var hasArrowWithoutEndpoint: Bool {
        guard let first = masked.firstIndex(where: { !$0.isSpace }),
              let last = masked.lastIndex(where: { !$0.isSpace })
        else { return false }
        return arrows.contains { $0.lowerBound <= first || $0.upperBound > last }
    }
}

/// An edge as written, before its ends are read as nodes.
struct FlowchartEdge {
    /// One or more nodes, separated by `&`.
    var left: ScalarText
    var label: ScalarText?
    /// One or more nodes, separated by `&`.
    var right: ScalarText
    var line: FlowchartEdgeLine
}

/// The look of an edge, given by its arrow.
struct FlowchartEdgeLine: Equatable {
    var hasTail: Bool
    var hasHead: Bool
    var startDecoration: EdgeDecoration?
    var endDecoration: EdgeDecoration?
    var style: EdgeStyle

    init(arrow: ScalarText) {
        var line = arrow
        startDecoration = line.first.flatMap(Self.decoration)
        if startDecoration != nil { line = line.dropFirst() }
        endDecoration = line.last.flatMap(Self.decoration)
        if endDecoration != nil { line = line.dropLast() }
        hasTail = line.first == "<"
        hasHead = line.last == ">"
        if line.contains("=") {
            style = .thick
        } else if line.contains(".") {
            style = .dotted
        } else {
            style = .solid
        }
    }

    private static func decoration(_ scalar: Unicode.Scalar) -> EdgeDecoration? {
        switch scalar {
        case "o": return .circle
        case "x": return .cross
        default: return nil
        }
    }
}

/// Finds the edges in a flowchart statement.
enum FlowchartEdgeReader {
    // MARK: Chains

    /// Split a chain such as `A --> B --> C` into one statement per arrow.
    ///
    /// - Returns: `nil` when the statement has fewer than two arrows, or a label
    ///   inside one of them.
    static func chain(in statement: FlowchartStatement) -> [ScalarText]? {
        let arrows = statement.arrows
        guard arrows.count >= 2, labelMatch(in: statement) == nil else { return nil }

        let text = statement.text
        let starts = [text.startIndex] + arrows.map(\.upperBound)
        let ends = arrows.map(\.lowerBound) + [text.endIndex]
        var nodes = zip(starts, ends).map { text[$0..<$1].trimmed() }
        var lines = arrows.map { text[$0] }
        for index in lines.indices {
            // A label between `|` after an arrow belongs to the arrow.
            let node = nodes[index + 1]
            guard let label = pipedLabel(at: node) else { continue }
            lines[index] = lines[index] + node[..<label.end]
            nodes[index + 1] = node[label.end...].trimmedStart()
        }
        guard !nodes.contains(where: \.isEmpty) else { return nil }

        let space = ScalarText(" ")
        return lines.indices.map { nodes[$0] + space + lines[$0] + space + nodes[$0 + 1] }
    }

    /// The label of a text that starts with `|label|`, and where the second `|` ends.
    private static func pipedLabel(at text: ScalarText) -> (label: ScalarText, end: Int)? {
        guard let inside = text.dropping(prefix: "|"), let end = inside.firstIndex(of: "|") else {
            return nil
        }
        return (inside[..<end], end + 1)
    }

    // MARK: Single edges

    /// Read a statement as one edge, using its first arrow.
    static func edge(in statement: FlowchartStatement) -> FlowchartEdge? {
        for syntax in LabelSyntax.allCases {
            guard let match = match(syntax, in: statement) else { continue }
            if let edge = edge(from: match, syntax: syntax, in: statement) { return edge }
        }
        return unlabelledEdge(in: statement)
    }

    /// The ways to write a label inside an arrow, in the order they are tried.
    private enum LabelSyntax: CaseIterable {
        case pipes, quotes, plain, dotted
    }

    private static func labelMatch(in statement: FlowchartStatement) -> LinearPattern.Match? {
        LabelSyntax.allCases.lazy.compactMap { match($0, in: statement) }.first
    }

    /// Match one label syntax. The conditions before each match only avoid work:
    /// no statement that fails them can match.
    private static func match(
        _ syntax: LabelSyntax, in statement: FlowchartStatement
    ) -> LinearPattern.Match? {
        let masked = statement.masked
        switch syntax {
        case .pipes:
            guard !statement.arrows.isEmpty, masked.contains("|") else { return nil }
            return FlowchartEdgePatterns.pipeLabel.match(masked)
        case .quotes:
            // The mask hides quoted text, so this pattern reads the statement itself.
            guard statement.text.contains("\"") else { return nil }
            return FlowchartEdgePatterns.quotedLabel.match(statement.text)
        case .plain:
            guard statement.arrows.count >= 2 else { return nil }
            return FlowchartEdgePatterns.plainLabel.match(masked)
        case .dotted:
            guard !statement.arrows.isEmpty, masked.contains(".") else { return nil }
            return FlowchartEdgePatterns.dottedLabel.match(masked)
        }
    }

    private static func edge(
        from match: LinearPattern.Match, syntax: LabelSyntax, in statement: FlowchartStatement
    ) -> FlowchartEdge? {
        func part(_ group: PatternGroup) -> ScalarText {
            match[group].map { statement.text[$0] } ?? []
        }
        var label = part(.label).trimmed()
        var arrow = part(.start) + part(.firstDash) + part(.secondDash) + part(.end)
        switch syntax {
        case .pipes:
            arrow = part(.arrow)
        case .quotes:
            break
        case .plain:
            label = label.trimmed(of: "|").trimmed()
        case .dotted:
            label = label.trimmed(of: ".")
            arrow = part(.start) + part(.firstDash) + ["."] + part(.secondDash) + part(.end)
        }
        let left = part(.left).trimmed()
        let right = part(.right).trimmed()
        guard !label.isEmpty, !left.isEmpty, !right.isEmpty else { return nil }
        return FlowchartEdge(
            left: left, label: label, right: right, line: FlowchartEdgeLine(arrow: arrow)
        )
    }

    private static func unlabelledEdge(in statement: FlowchartStatement) -> FlowchartEdge? {
        guard !statement.arrows.isEmpty,
              let match = FlowchartEdgePatterns.unlabelled.match(statement.masked),
              let leftRange = match[.left], let arrowRange = match[.arrow],
              let rightRange = match[.right]
        else { return nil }

        let left = statement.text[leftRange].trimmed()
        var arrow = statement.text[arrowRange]
        var right = statement.text[rightRange].trimmed()
        if let mark = right.first, mark == "o" || mark == "x",
           let next = right.dropFirst().first, next.isSpace {
            // `A --> o B`: the mark belongs to the arrow.
            arrow += [mark]
            right = right.dropFirst().trimmedStart()
        }
        var label: ScalarText?
        if let piped = pipedLabel(at: right) {
            label = piped.label.trimmed()
            right = right[piped.end...].trimmed()
        }
        guard !left.isEmpty, !right.isEmpty else { return nil }
        return FlowchartEdge(
            left: left, label: label, right: right, line: FlowchartEdgeLine(arrow: arrow)
        )
    }
}
