// FlowchartParser.swift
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

/// Parses flowcharts.
///
/// The parser reads one statement at a time and adds what it finds to the graph.
/// Statements that make no sense are ignored, except those with a broken arrow.
struct FlowchartParser {
    /// Most edges, subgraph members and class assignments a flowchart may have,
    /// taken together, with the characters of copied edge labels.
    ///
    /// A few statements multiply: `A & B -->|text| C & D` stands for four edges with
    /// the same label, and a node is a member of every subgraph around it. Without
    /// these a source cannot hold more than it has bytes, so the size limit of a source
    /// serves here as well. It stops a small text from filling the memory, and from
    /// taking minutes: every edge is worked on with its label.
    static let maxExpansion = MermaidRenderGuard.maxSourceBytes

    var graph = Graph()
    /// Indices into `graph.subgraphs` of the open subgraphs, outermost first.
    private var openSubgraphs: [Int] = []
    /// The members of each subgraph, to find out quickly whether a node is one.
    private var members: [Set<String>] = []
    private var expansion = 0

    /// Parse `source`.
    ///
    /// - Throws: `MermaidSyntaxError` for a broken arrow or directive;
    ///   `MermaidError.tooLarge` above `maxExpansion`;
    ///   `MermaidError.internalFailure` where the Rust renderer fails as well;
    ///   `CancellationError` when the task is cancelled.
    static func parse(_ source: ScalarText) throws -> ParsedDiagram {
        let preprocessed = try Preprocessor.trimmedLines(of: source)
        var parser = FlowchartParser()
        for line in preprocessed.lines {
            try Task.checkCancellation()
            for statement in Preprocessor.statements(in: line) {
                try parser.read(statement)
            }
        }
        return ParsedDiagram(graph: parser.graph, settings: preprocessed.settings)
    }

    private init() {}

    private mutating func read(_ statement: ScalarText) throws {
        if let direction = Self.header(statement) {
            graph.direction = direction ?? graph.direction
        } else if statement.equals("end") {
            _ = openSubgraphs.popLast()
        } else if let header = Self.argument(of: "subgraph", in: statement) {
            try openSubgraph(header)
        } else if let direction = Self.direction(in: statement) {
            if let innermost = openSubgraphs.last {
                graph.subgraphs[innermost].direction = direction
            } else {
                graph.direction = direction
            }
        } else if try readStyling(statement) {
            return
        } else if let (id, link) = Self.link(in: statement) {
            graph.nodeLinks[id] = link
        } else if !["accTitle", "accDescr", "title "].contains(where: statement.hasPrefix) {
            try readEdgesOrNode(statement)
        }
    }

    /// Count `count` more elements towards `maxExpansion`.
    mutating func expand(by count: Int) throws {
        expansion += count
        guard expansion <= Self.maxExpansion else { throw MermaidError.tooLarge }
    }

    // MARK: Header and directions

    /// Read `flowchart LR` or `graph LR`.
    ///
    /// - Returns: `nil` when the statement is not a header; otherwise the
    ///   direction, itself `nil` when the token is not one.
    private static func header(_ statement: ScalarText) -> Direction?? {
        guard let argument = argument(of: "flowchart", in: statement)
            ?? argument(of: "graph", in: statement)
        else { return nil }
        let token = argument.prefix(while: \.isWord)
        return token.isEmpty ? nil : .some(Direction(token: token.string))
    }

    /// The text after `keyword` and the whitespace that must follow it.
    private static func argument(of keyword: String, in statement: ScalarText) -> ScalarText? {
        guard let rest = statement.dropping(prefix: keyword), rest.first?.isSpace == true else {
            return nil
        }
        return rest.trimmedStart()
    }

    /// Read `direction LR`.
    private static func direction(in statement: ScalarText) -> Direction? {
        guard statement.hasPrefix("direction") else { return nil }
        let words = statement.words()
        guard words.count == 2, words[0].equals("direction") else { return nil }
        return Direction(token: words[1].string)
    }

    // MARK: Subgraphs

    private mutating func openSubgraph(_ header: ScalarText) throws {
        let (base, classes) = NodeToken.splitClasses(header)
        let (id, label) = try Self.subgraphName(base)
        graph.subgraphs.append(
            Subgraph(id: id, label: label, nodes: [], direction: nil, icon: nil)
        )
        members.append([])
        openSubgraphs.append(graph.subgraphs.count - 1)
        if let id, !classes.isEmpty {
            graph.subgraphClasses[id, default: []].append(contentsOf: classes)
        }
    }

    /// Read `id[label]`, a single word that is both, or a label of several words.
    private static func subgraphName(_ text: ScalarText) throws -> (id: String?, label: String) {
        if text.isEmpty { return (nil, "Subgraph") }
        if let parts = try NodeToken.bracketedLabel(text) { return (parts.id.string, parts.label) }
        let isQuoted = text.contains("\"") || text.contains("'")
        if !isQuoted && !text.contains(where: \.isSpace) { return (text.string, text.string) }
        return (nil, NodeToken.removingQuotes(from: text))
    }

    // MARK: Nodes and edges

    private mutating func readEdgesOrNode(_ text: ScalarText) throws {
        let statement = FlowchartStatement(text)
        if statement.hasArrowWithoutEndpoint { throw Self.invalidEdge(text) }

        if let chain = FlowchartEdgeReader.chain(in: statement) {
            var hasEdge = false
            for link in chain.map(FlowchartStatement.init) {
                if try addEdge(link) {
                    hasEdge = true
                } else if !link.arrows.isEmpty {
                    throw Self.invalidEdge(link.text)
                }
            }
            if hasEdge { return }
        }
        if try addEdge(statement) { return }
        if !statement.arrows.isEmpty { throw Self.invalidEdge(text) }

        if text.firstRange(of: "--") != nil { return }
        let token = try NodeToken(text)
        if !token.id.isEmpty { try addNode(token) }
    }

    private static func invalidEdge(_ statement: ScalarText) -> MermaidSyntaxError {
        MermaidSyntaxError(message: "invalid flowchart edge syntax: \(statement.string)")
    }

    /// Add the edges of `statement` and the nodes at their ends.
    ///
    /// - Returns: whether the statement is an edge.
    private mutating func addEdge(_ statement: FlowchartStatement) throws -> Bool {
        guard let edge = FlowchartEdgeReader.edge(in: statement) else { return false }
        let sources = try addNodes(edge.left)
        let targets = try addNodes(edge.right)
        let label = edge.label?.string
        let edgeCount = sources.count * targets.count
        // The first edge has the label that stands in the source, the others a copy.
        try expand(by: edgeCount + max(edgeCount - 1, 0) * (edge.label?.count ?? 0))
        for source in sources {
            for target in targets {
                graph.edges.append(Edge(
                    from: source, to: target, label: label,
                    directed: edge.line.hasTail || edge.line.hasHead,
                    arrowStart: edge.line.hasTail, arrowEnd: edge.line.hasHead,
                    startDecoration: edge.line.startDecoration,
                    endDecoration: edge.line.endDecoration, style: edge.line.style
                ))
            }
        }
        return true
    }

    /// Add the nodes of a list separated by `&` and return their ids.
    private mutating func addNodes(_ list: ScalarText) throws -> [String] {
        try BracketMask.splitOnAmpersand(list).map { text in
            let token = try NodeToken(text)
            try addNode(token)
            return token.id
        }
    }

    private mutating func addNode(_ token: NodeToken) throws {
        graph.ensureNode(token.id, label: token.label, shape: token.shape)
        if !token.classes.isEmpty {
            graph.nodeClasses[token.id, default: []].append(contentsOf: token.classes)
        }
        // Whatever is in a subgraph is in all those around it as well, so the first one
        // that has the node, from the inside out, ends the search.
        for index in openSubgraphs.reversed() {
            guard members[index].insert(token.id).inserted else { break }
            try expand(by: 1)
            graph.subgraphs[index].nodes.append(token.id)
        }
    }
}
