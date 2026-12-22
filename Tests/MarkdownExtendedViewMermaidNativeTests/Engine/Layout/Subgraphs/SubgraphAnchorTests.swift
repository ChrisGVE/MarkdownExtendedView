// SubgraphAnchorTests.swift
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

/// Tests the nodes that stand for subgraphs, and the directions of subgraphs.
final class SubgraphAnchorTests: XCTestCase {

    func testAnchorsMatchTheRustRenderer() throws {
        for entry in try SubgraphFixtures.cases() {
            let graph = try entry.graph.graph()
            var nodes = entry.nodes
            XCTAssertEqual(
                graph.subgraphs.map { Subgraphs.subgraphAnchorId($0, nodes: nodes) },
                entry.anchorIds, entry.name
            )
            let anchorIds = Subgraphs.markSubgraphAnchorNodesHidden(graph, nodes: &nodes)
            XCTAssertEqual(anchorIds, Set(entry.anchorIds.compactMap { $0 }), entry.name)
            XCTAssertEqual(
                graph.subgraphs.map {
                    Subgraphs.pickSubgraphAnchorChild($0, graph: graph, anchorIds: anchorIds)
                },
                entry.anchorChildren, entry.name
            )
        }
    }

    func testAnchorsAreHidden() throws {
        try compareSubgraphPass("markHidden", changing: 20) { _, graph, nodes in
            _ = Subgraphs.markSubgraphAnchorNodesHidden(graph, nodes: &nodes)
        }
    }

    func testAnchorSizes() throws {
        try compareSubgraphPass("anchorSizes", changing: 20) { entry, graph, nodes in
            let info = try Subgraphs.applySubgraphAnchorSizes(
                graph, nodes: &nodes, theme: entry.theme, config: entry.config
            )
            XCTAssertEqual(info, entry.recordedAnchorInfo, entry.name)
        }
    }

    func testMembersAreAlignedToAnchors() throws {
        try compareSubgraphPass("alignToAnchors", changing: 20) { entry, graph, nodes in
            try Subgraphs.alignSubgraphsToAnchorNodes(
                graph, anchorInfo: entry.recordedAnchorInfo, nodes: &nodes, config: entry.config
            )
        }
    }

    func testAnchorsShrinkToTheMiddleOfTheBox() throws {
        try compareSubgraphPass("anchors", changing: 20) { entry, graph, nodes in
            let boxes = try Subgraphs.buildSubgraphLayouts(
                graph, nodes: nodes, theme: entry.theme, config: entry.config
            )
            Subgraphs.applySubgraphAnchors(graph, subgraphs: boxes, nodes: &nodes)
        }
    }

    func testAnchorIsTheNodeWithTheIdBeforeTheOneWithTheLabel() {
        var diagram = SmallDiagram()
        diagram.add("cluster_1", x: 0, y: 0)
        diagram.add("Cluster", x: 30, y: 0)
        let subgraph = Subgraph(id: "cluster_1", label: "Cluster", nodes: ["A", "B"])
        XCTAssertEqual(Subgraphs.subgraphAnchorId(subgraph, nodes: diagram.nodes), "cluster_1")
    }

    func testMemberIsNoAnchorOfItsOwnSubgraph() {
        var diagram = SmallDiagram()
        diagram.add("cluster_1", x: 0, y: 0)
        let subgraph = Subgraph(id: "cluster_1", label: "Cluster", nodes: ["cluster_1", "A"])
        XCTAssertNil(Subgraphs.subgraphAnchorId(subgraph, nodes: diagram.nodes))
    }

    func testAnchorOutsideOfTheMembersGetsTheBox() throws {
        var diagram = SmallDiagram()
        diagram.add("A", x: 0, y: 0, width: 40, height: 24)
        diagram.add("B", x: 60, y: 0, width: 40, height: 24)
        diagram.add("cluster_anchor", x: 160, y: 80, width: 24, height: 24)
        diagram.graph.subgraphs = [
            Subgraph(id: "cluster_anchor", label: "Cluster", nodes: ["A", "B"])
        ]

        let boxes = try Subgraphs.buildSubgraphLayouts(
            diagram.graph, nodes: diagram.nodes, theme: .modern, config: LayoutConfig()
        )
        Subgraphs.applySubgraphAnchors(diagram.graph, subgraphs: boxes, nodes: &diagram.nodes)

        let anchor = try diagram.node("cluster_anchor")
        XCTAssertEqual(anchor.anchorSubgraph, 0)
        XCTAssertEqual(anchor.width, 2)
        XCTAssertEqual(anchor.height, 2)
    }

    // MARK: Directions

    func testDirectionOverrides() throws {
        try compareSubgraphPass("directions", changing: 20) { entry, graph, nodes in
            try Subgraphs.applySubgraphDirectionOverrides(
                graph, nodes: &nodes, config: entry.config, skipping: []
            )
        }
        try compareSubgraphPass("directionsOfOthers", changing: 20) { entry, graph, nodes in
            try Subgraphs.applySubgraphDirectionOverrides(
                graph, nodes: &nodes, config: entry.config,
                skipping: Set(entry.recordedAnchorInfo.values.map(\.subgraphIndex))
            )
        }
    }

    func testSubgraphKeepsItsOwnDirection() throws {
        var diagram = SmallDiagram()
        diagram.add("A", x: 0, y: 0, width: 60, height: 36)
        diagram.add("B", x: 0, y: 80, width: 60, height: 36)
        diagram.add("C", x: 0, y: 160, width: 60, height: 36)
        diagram.graph.edges = [RankingFixtures.edge("A", "B"), RankingFixtures.edge("B", "C")]
        diagram.graph.subgraphs = [
            Subgraph(id: "sg", label: "Loop", nodes: ["A", "B", "C"], direction: .leftRight)
        ]
        try Subgraphs.applySubgraphDirectionOverrides(
            diagram.graph, nodes: &diagram.nodes, config: LayoutConfig(), skipping: []
        )
        XCTAssertLessThan(try diagram.node("A").x, try diagram.node("B").x)
        XCTAssertLessThan(try diagram.node("B").x, try diagram.node("C").x)
        XCTAssertEqual(Set(diagram.nodes.values.map(\.y)), [0])
    }
}

extension SubgraphFixtures.Case {
    var recordedAnchorInfo: [String: SubgraphAnchorInfo] {
        anchorInfo.mapValues {
            SubgraphAnchorInfo(subgraphIndex: Int($0[0]), paddingX: $0[1], topPadding: $0[2])
        }
    }
}
