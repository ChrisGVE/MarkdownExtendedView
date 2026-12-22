// SubgraphGroupTests.swift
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

/// Tests the passes that place whole groups: composite states, regions and bands.
final class SubgraphGroupTests: XCTestCase {

    func testStateLayouts() throws {
        try compareSubgraphPass("stateLayouts", changing: 50) { entry, graph, nodes in
            try Subgraphs.applyStateSubgraphLayouts(
                graph, nodes: &nodes, config: entry.config, skipping: []
            )
        }
        try compareSubgraphPass("stateLayoutsOfOthers", changing: 20) { entry, graph, nodes in
            try Subgraphs.applyStateSubgraphLayouts(
                graph, nodes: &nodes, config: entry.config,
                skipping: Set(entry.recordedAnchorInfo.values.map(\.subgraphIndex))
            )
        }
    }

    func testRegionBands() throws {
        try compareSubgraphPass("regionBands", changing: 5) { entry, graph, nodes in
            try Subgraphs.applyOrthogonalRegionBands(graph, nodes: &nodes, config: entry.config)
        }
    }

    func testBands() throws {
        try compareSubgraphPass("bands", changing: 50) { entry, graph, nodes in
            try Subgraphs.applySubgraphBands(graph, nodes: &nodes, config: entry.config)
        }
    }

    func testAllPassesInOrder() throws {
        try compareSubgraphPass("allPasses", changing: 50) { entry, graph, nodes in
            let info = entry.recordedAnchorInfo
            try Subgraphs.applySubgraphNodeLayoutPasses(
                graph, nodes: &nodes, config: entry.config,
                anchoredIndices: Set(info.values.map(\.subgraphIndex)), anchorInfo: info
            )
        }
        try compareSubgraphPass("allPassesWithoutAnchors", changing: 30) { entry, graph, nodes in
            try Subgraphs.applySubgraphNodeLayoutPasses(
                graph, nodes: &nodes, config: entry.config, anchoredIndices: [], anchorInfo: [:]
            )
        }
    }

    func testGroupsOnAPathStartAtTheSameHeight() throws {
        var diagram = SmallDiagram()
        diagram.graph.direction = .leftRight
        diagram.add("A", x: 0, y: 10)
        diagram.add("B", x: 40, y: 10)
        diagram.add("C", x: 120, y: 90)
        diagram.add("D", x: 160, y: 90)
        diagram.graph.subgraphs = [
            Subgraph(id: "sg1", label: "One", nodes: ["A", "B"]),
            Subgraph(id: "sg2", label: "Two", nodes: ["C", "D"]),
        ]
        diagram.graph.edges = [RankingFixtures.edge("B", "C")]
        try Subgraphs.applySubgraphBands(
            diagram.graph, nodes: &diagram.nodes, config: LayoutConfig()
        )
        XCTAssertEqual(try diagram.node("A").y, try diagram.node("C").y)
    }

    func testRegionsOfAStateFollowEachOther() throws {
        var diagram = SmallDiagram()
        diagram.graph.direction = .leftRight
        diagram.add("A", x: 0, y: 0)
        diagram.add("B", x: 35, y: 0)
        diagram.add("C", x: 10, y: 40)
        diagram.add("D", x: 45, y: 40)
        diagram.graph.subgraphs = [
            Subgraph(id: "parent", label: "Parent", nodes: ["A", "B", "C", "D"]),
            Subgraph(id: "__region_1", label: "", nodes: ["A", "B"]),
            Subgraph(id: "__region_2", label: "", nodes: ["C", "D"]),
        ]
        var config = LayoutConfig()
        config.rankSpacing = 40
        try Subgraphs.applyOrthogonalRegionBands(
            diagram.graph, nodes: &diagram.nodes, config: config
        )
        XCTAssertEqual(try diagram.node("C").x, try diagram.node("B").x + 30 + 24)
        XCTAssertEqual(try diagram.node("D").x, try diagram.node("C").x + 35)
    }
}
