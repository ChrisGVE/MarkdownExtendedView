// ParsedSubgraphTests.swift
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

/// Parses, measures and places the flowchart sources up to the end of the spacing
/// passes, without recorded input, and compares each stage with the Rust renderer.
final class ParsedSubgraphTests: XCTestCase {

    func testNodesOfParsedFlowchartsMatchTheRustRenderer() throws {
        let recorded = Dictionary(
            try SubgraphFixtures.cases().map { ($0.name, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var count = 0
        for (name, source) in try ParserFixtures.sources() where name.hasPrefix("flowchart/") {
            let graph = try MermaidParser.parse(source).graph
            var config = FlowchartPolicy.applyInitialConfigHeuristics(graph, config: LayoutConfig())
            var nodes = try measuredNodes(graph, config: config)
            FlowchartPolicy.applyMeasuredSpacingHeuristics(
                graph, theme: .modern, config: &config, nodes: nodes
            )
            try assertPlaces(nodes, equal: recorded["\(name) measured"], name)

            let info = try placeByRank(graph, nodes: &nodes, config: config)
            try assertPlaces(nodes, equal: recorded["\(name) placed"], name)

            try Subgraphs.applySubgraphNodeLayoutPasses(
                graph, nodes: &nodes, config: config,
                anchoredIndices: Set(info.values.map(\.subgraphIndex)), anchorInfo: info
            )
            try SubgraphSpacing.applyFlowchartNodeLayoutCleanup(
                graph, nodes: &nodes, theme: .modern, config: config
            )
            try assertPlaces(nodes, equal: recorded["\(name) cleaned"], name)
            count += 1
        }
        XCTAssertGreaterThanOrEqual(count, 10)
    }

    private func assertPlaces(
        _ nodes: SortedMap<String, NodeLayout>, equal recorded: SubgraphFixtures.Case?,
        _ name: String, line: UInt = #line
    ) throws {
        let expected = try XCTUnwrap(recorded, name, line: line).nodes
        XCTAssertEqual(nodes.keys, expected.keys, name, line: line)
        for (node, other) in zip(nodes.values, expected.values) {
            XCTAssertEqual(
                [node.x, node.y, node.width, node.height],
                [other.x, other.y, other.width, other.height], "\(name) \(node.id)", line: line
            )
            XCTAssertEqual(node.hidden, other.hidden, "\(name) \(node.id)", line: line)
        }
    }

    /// Size the anchor nodes, and place all nodes except the members that will be put
    /// on them.
    private func placeByRank(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig
    ) throws -> [String: SubgraphAnchorInfo] {
        _ = Subgraphs.markSubgraphAnchorNodesHidden(graph, nodes: &nodes)
        let info = try Subgraphs.applySubgraphAnchorSizes(
            graph, nodes: &nodes, theme: .modern, config: config
        )
        let anchored = Set(info.values.flatMap { graph.subgraphs[$0.subgraphIndex].nodes })
        try ManualLayout.assignPositionsManual(
            graph: graph,
            nodeIds: graph.nodes.keys.filter { !anchored.contains($0) }
                .sorted { graph.nodeOrder[$0] ?? .max < graph.nodeOrder[$1] ?? .max },
            edges: graph.edges, config: config, nodes: &nodes
        )
        return info
    }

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
