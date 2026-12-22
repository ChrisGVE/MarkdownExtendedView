// ERParser.swift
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
/// Parses entity-relationship diagrams.
///
/// The parser reads one line at a time. A line that is nothing else names an entity.
struct ERParser {
    private var graph = Graph()
    /// The attributes of each entity, by its name.
    private var attributes = NamedEntries<[String]>()
    /// The entity whose `{` has no `}` yet.
    private var openEntity: Int?

    /// Parse `source`.
    ///
    /// No statement stands for more elements than it names, so the size limit of a
    /// source bounds the graph as well.
    ///
    /// - Throws: `MermaidSyntaxError` for a broken directive; `CancellationError`.
    static func parse(_ source: ScalarText) throws -> ParsedDiagram {
        let preprocessed = try Preprocessor.trimmedLines(of: source)
        var parser = ERParser()
        parser.graph.kind = .er
        for line in preprocessed.lines {
            try Task.checkCancellation()
            parser.read(line)
        }
        parser.finish()
        return ParsedDiagram(graph: parser.graph, settings: preprocessed.settings)
    }

    private init() {}

    private mutating func read(_ line: ScalarText) {
        if line.hasPrefixIgnoringASCIICase("erdiagram") { return }
        if let direction = Direction(statement: line) {
            graph.direction = direction
        } else if let openEntity {
            readBody(line, of: openEntity)
        } else if let relation = ERRelation(line) {
            let from = number(of: relation.left)
            let to = number(of: relation.right)
            graph.edges.append(
                relation.edge(from: attributes.names[from], to: attributes.names[to])
            )
        } else if let (before, after) = line.splitOnce("{") {
            let name = NodeToken.removingQuotes(from: before)
            if !name.isEmpty { readBody(after.trimmed(), of: number(of: name)) }
        } else {
            let name = NodeToken.removingQuotes(from: line)
            if !name.isEmpty { _ = number(of: name) }
        }
    }

    private mutating func number(of name: String) -> Int {
        attributes.number(of: name, newEntry: [])
    }

    /// Read a line between the braces of an entity, or what is left of one.
    private mutating func readBody(_ line: ScalarText, of number: Int) {
        let brace = line.firstIndex(of: "}")
        let attribute = line[..<(brace ?? line.endIndex)].trimmed()
        if !attribute.isEmpty { attributes[number].append(attribute.string) }
        openEntity = brace == nil ? number : nil
    }

    /// Add the entities. The label is the name, then `---` and the attributes.
    private mutating func finish() {
        graph.addNodes(attributes.indices.map { number in
            let name = attributes.names[number]
            let lines = attributes[number].isEmpty ? [name] : [name, "---"] + attributes[number]
            return Node(id: name, label: lines.joined(separator: "\n"), shape: .roundRect)
        })
    }
}

/// A statement such as `CUSTOMER ||--o{ ORDER : places`.
struct ERRelation {
    var left: String
    var right: String
    private var label: String?
    private var leftCardinality: EdgeDecoration?
    private var rightCardinality: EdgeDecoration?
    private var style: EdgeStyle

    /// Read `line`. `nil` when it has no `--` or `..` between two entities.
    init?(_ line: ScalarText) {
        let (relation, label) = line.splitLabel()
        self.label = label
        let parts: (before: ScalarText, after: ScalarText)
        if let solid = relation.splitOnce("--") {
            (parts, style) = (solid, .solid)
        } else if let dotted = relation.splitOnce("..") {
            (parts, style) = (dotted, .dotted)
        } else {
            return nil
        }

        let before = parts.before.trimmed()
        let leftMark = before.suffix(Self.markLength(before.reversed()))
        left = NodeToken.removingQuotes(from: before.dropLast(leftMark.count))
        leftCardinality = Self.cardinality(leftMark)

        let after = parts.after.trimmed()
        let rightMark = after.prefix(Self.markLength(after))
        right = NodeToken.removingQuotes(from: after.dropFirst(rightMark.count))
        rightCardinality = Self.cardinality(rightMark)
        if left.isEmpty || right.isEmpty { return nil }
    }

    /// The edge between the two entities.
    func edge(from: String, to: String) -> Edge {
        Edge(
            from: from, to: to, label: label, directed: false, arrowStart: false, arrowEnd: false,
            startDecoration: leftCardinality, endDecoration: rightCardinality, style: style
        )
    }

    /// How many scalars at the start of `text` belong to the cardinality, at most
    /// two. An `o` counts even when it is part of a name, as in `Zoo--Animal`.
    private static func markLength(_ text: some Sequence<Unicode.Scalar>) -> Int {
        text.prefix(2).prefix { "|o{}".unicodeScalars.contains($0) }.count
    }

    private static func cardinality(_ mark: ScalarText) -> EdgeDecoration? {
        switch mark.string {
        case "||", "|": return .crowsFootOne
        case "o|", "|o", "o": return .crowsFootZeroOne
        case "|{", "}|": return .crowsFootMany
        case "o{", "}o", "}", "{": return .crowsFootZeroMany
        default: return nil
        }
    }
}
