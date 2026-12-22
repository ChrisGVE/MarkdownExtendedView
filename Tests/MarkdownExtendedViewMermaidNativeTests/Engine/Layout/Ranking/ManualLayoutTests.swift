// ManualLayoutTests.swift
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

import XCTest

@testable import MarkdownExtendedViewMermaidNative

final class ManualLayoutTests: XCTestCase {

    func testEdgesThatDoNotLeadDownAreKept() throws {
        var ordering = ManualLayout.RankOrdering(
            ranks: [0, 1], nodeOrder: ["A": 0, "B": 1], numbering: NodeNumbering(["A", "B"])
        )
        try ordering.addEdges([RankingFixtures.edge("A", "B"), RankingFixtures.edge("B", "A")])
        XCTAssertEqual(ordering.links, [NumberedEdge(from: 0, to: 1), NumberedEdge(from: 1, to: 0)])
    }

    func testLongEdgeGetsAPlaceholderInEachRankItPasses() throws {
        var ordering = ManualLayout.RankOrdering(
            ranks: [0, 3], nodeOrder: ["A": 0, "B": 1], numbering: NodeNumbering(["A", "B"])
        )
        try ordering.addEdges([RankingFixtures.edge("A", "B")])
        XCTAssertEqual(ordering.numbering.ids, ["A", "B", "__dummy_0__", "__dummy_1__"])
        XCTAssertEqual(try ordering.orderedRanks(passes: 1), [[0], [2], [3], [1]])
        XCTAssertEqual(
            ordering.links,
            [
                NumberedEdge(from: 0, to: 2), NumberedEdge(from: 2, to: 3),
                NumberedEdge(from: 3, to: 1),
            ]
        )
    }

    private struct LayoutCase: Decodable {
        var name: String
        var graph: RankingFixtures.RecordedGraph
        var nodeIds: [String]
        var edges: [RankingFixtures.RecordedEdge]
        var config: RankingFixtures.RecordedConfig
        var before: [RankingFixtures.RecordedNode]
        var after: [RankingFixtures.RecordedNode]
    }

    func testPositionsMatchTheRustRenderer() throws {
        let cases = try RankingFixtures.cases(LayoutCase.self, "manual-layouts")
        XCTAssertGreaterThan(cases.count, 70)
        for entry in cases {
            var nodes = RankingFixtures.nodes(entry.before)
            try ManualLayout.assignPositionsManual(
                graph: entry.graph.graph(), nodeIds: entry.nodeIds,
                edges: entry.edges.map { try $0.edge() }, config: entry.config.config, nodes: &nodes
            )
            XCTAssertEqual(nodes, RankingFixtures.nodes(entry.after), entry.name)
        }
    }

    /// Parses, measures and places the flowchart sources, without recorded input.
    ///
    /// Sources with subgraphs are left out, because the nodes that stand for a
    /// subgraph are sized by another step.
    func testPositionsOfParsedFlowchartsMatchTheRustRenderer() throws {
        let sources = try ParserFixtures.sources()
        var count = 0
        for entry in try RankingFixtures.cases(LayoutCase.self, "manual-layouts") {
            guard entry.name.hasPrefix("flowchart/"), entry.graph.subgraphs.isEmpty else { continue }
            count += 1
            let graph = try MermaidParser.parse(try XCTUnwrap(sources[entry.name])).graph
            var config = FlowchartPolicy.applyInitialConfigHeuristics(graph, config: LayoutConfig())
            var nodes = try measuredNodes(graph, config: config)
            FlowchartPolicy.applyMeasuredSpacingHeuristics(
                graph, theme: .modern, config: &config, nodes: nodes
            )
            try ManualLayout.assignPositionsManual(
                graph: graph, nodeIds: entry.nodeIds, edges: graph.edges, config: config,
                nodes: &nodes
            )
            XCTAssertEqual(nodes.keys, entry.after.map(\.id), entry.name)
            for (node, expected) in zip(nodes.values, entry.after) {
                XCTAssertEqual(node.x, expected.x, "\(entry.name) \(node.id)")
                XCTAssertEqual(node.y, expected.y, "\(entry.name) \(node.id)")
            }
        }
        XCTAssertGreaterThanOrEqual(count, 5)
    }

    /// The nodes of `graph` at the size a flowchart gives them.
    private func measuredNodes(
        _ graph: Graph, config: LayoutConfig
    ) throws -> SortedMap<String, NodeLayout> {
        let theme = Theme.modern
        var nodes = SortedMap<String, NodeLayout>()
        for (id, node) in graph.nodes {
            let label = LayoutText.measureLabel(
                node.label, fontSize: theme.fontSize, config: config, wrap: true,
                fontFamily: theme.fontFamily
            )
            let size = NodeSizing.shapeSize(
                node.shape, label: label, config: config, theme: theme, kind: graph.kind
            )
            nodes[id] = NodeLayouts.buildNodeLayout(
                node, label: label, width: size.width, height: size.height, style: NodeStyle(),
                graph: graph
            )
        }
        return nodes
    }
}
