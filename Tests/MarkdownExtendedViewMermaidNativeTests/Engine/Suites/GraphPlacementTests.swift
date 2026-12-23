// GraphPlacementTests.swift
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

/// The tests that the Rust renderer keeps next to its layout function: where nodes and
/// subgraphs are placed. Those of single functions are with the functions.
final class GraphPlacementTests: XCTestCase {

    // MARK: Graphs without a source

    private func twoNodes() -> Graph {
        var graph = Graph()
        graph.direction = .leftRight
        graph.ensureNode("A", label: "Alpha", shape: .rectangle)
        graph.ensureNode("B", label: "Beta", shape: .rectangle)
        graph.edges = [RankingFixtures.edge("A", "B")]
        return graph
    }

    private func layout(of graph: Graph) throws -> Layout {
        try LayoutEngine.computeLayout(graph: graph, theme: .modern, config: LayoutConfig())
    }

    func testLongLabelsAreWrapped() {
        var config = LayoutConfig()
        config.maxLabelWidthChars = 8
        let block = LayoutText.measureLabel("this is a long label", theme: .modern, config: config)
        XCTAssertGreaterThan(block.lines.count, 1)
    }

    func testNodesArePlaced() throws {
        let layout = try layout(of: twoNodes())
        XCTAssertGreaterThanOrEqual(try layout.node("B").x, try layout.node("A").x)
    }

    func testNodeThatOnlyAnEdgeNamesIsAdded() throws {
        var graph = Graph()
        graph.direction = .leftRight
        graph.ensureNode("A", label: "Alpha", shape: .rectangle)
        graph.edges = [RankingFixtures.edge("A", "B")]
        let layout = try layout(of: graph)
        XCTAssertNotNil(layout.nodes["A"])
        XCTAssertNotNil(layout.nodes["B"])
        XCTAssertEqual(layout.edges.count, 1)
    }

    func testEdgeStyleMergesTheDefaultAndTheEdgesOwn() throws {
        var graph = twoNodes()
        graph.direction = .topDown
        graph.edgeStyleDefault = EdgeStyleOverride(stroke: "#111111", labelColor: "#222222")
        graph.edgeStyles[0] = EdgeStyleOverride(strokeWidth: 4)
        let style = try layout(of: graph).edge("A", "B").overrideStyle
        XCTAssertEqual(style.stroke, "#111111")
        XCTAssertEqual(style.strokeWidth, 4)
        XCTAssertEqual(style.labelColor, "#222222")
    }

    // MARK: Directions

    func testNextNodeIsToTheLeft() throws {
        let layout = try RepositoryDiagrams.layout(of: "flowchart RL\n    A --> B\n")
        let (a, b) = (try layout.node("A"), try layout.node("B"))
        XCTAssertLessThanOrEqual(b.x + b.width, a.x + 1)
    }

    func testNextNodeIsAbove() throws {
        let layout = try RepositoryDiagrams.layout(of: "flowchart BT\n    A --> B\n")
        let (a, b) = (try layout.node("A"), try layout.node("B"))
        XCTAssertLessThanOrEqual(b.y + b.height, a.y + 1)
    }

    func testNodesAfterACycleArePlacedBehindIt() throws {
        let edges = "A --> B\nB --> C\nC --> A\nC --> D\n"
        let right = try RepositoryDiagrams.layout(of: "flowchart LR\n" + edges)
        var (a, b, c, d) = (
            try right.node("A"), try right.node("B"), try right.node("C"), try right.node("D")
        )
        XCTAssertLessThan(a.x, b.x)
        XCTAssertLessThan(b.x, c.x)
        XCTAssertGreaterThanOrEqual(d.x, c.x + c.width - 1)

        let left = try RepositoryDiagrams.layout(of: "flowchart RL\n" + edges)
        (a, b, c, d) = (
            try left.node("A"), try left.node("B"), try left.node("C"), try left.node("D")
        )
        XCTAssertGreaterThan(a.x, b.x)
        XCTAssertGreaterThan(b.x, c.x)
        XCTAssertLessThanOrEqual(d.x + d.width, c.x + 1)
    }

    func testSeparatePartsAreAlignedAndFollowEachOther() throws {
        let layout = try RepositoryDiagrams.layout(of: "flowchart LR\n    A --> B\n    C --> D\n")
        let (a, b) = (try layout.node("A"), try layout.node("B"))
        let (c, d) = (try layout.node("C"), try layout.node("D"))
        XCTAssertLessThan(abs(a.y - c.y), 1)
        XCTAssertLessThan(abs(b.y - d.y), 1)
        XCTAssertGreaterThanOrEqual(c.x, max(a.x, b.x + b.width) - 1)
    }

    // MARK: Subgraphs

    func testSubgraphsEncloseTheirNodes() throws {
        let layout = try RepositoryDiagrams.layout(of: """
            flowchart LR
                subgraph API
                    A[Gateway]
                    B[Worker]
                end
                subgraph Data
                    C[Store]
                end
                A --> B
                B --> C
            """)
        for group in layout.subgraphs {
            for id in group.nodes {
                let node = try layout.node(id)
                let name = "\(id) in \(group.label)"
                XCTAssertGreaterThanOrEqual(node.x, group.x - 1, name)
                XCTAssertGreaterThanOrEqual(node.y, group.y - 1, name)
                XCTAssertLessThanOrEqual(node.x + node.width, group.x + group.width + 1, name)
                XCTAssertLessThanOrEqual(node.y + node.height, group.y + group.height + 1, name)
            }
        }
    }

    func testSubgraphsDoNotOverlap() throws {
        let layout = try RepositoryDiagrams.layout(of: """
            flowchart LR
                subgraph API
                    A[Gateway]
                    B[Worker]
                end
                subgraph Data
                    C[Store]
                    D[Replica]
                end
                A --> C
                B --> D
            """)
        XCTAssertGreaterThanOrEqual(layout.subgraphs.count, 2)
        for (index, left) in layout.subgraphs.enumerated() {
            for right in layout.subgraphs.dropFirst(index + 1) {
                XCTAssertFalse(LayoutChecks.overlap(left, right), "\(left.label), \(right.label)")
            }
        }
    }

    func testSubgraphKeepsItsNodesInARow() throws {
        let layout = try RepositoryDiagrams.fixtureLayout("flowchart/subgraph_direction")
        let (a, b, c) = (try layout.node("A"), try layout.node("B"), try layout.node("C"))
        XCTAssertLessThan(a.x, b.x)
        XCTAssertLessThan(b.x, c.x)
        XCTAssertLessThan(abs(a.y - b.y), 1)
        XCTAssertLessThan(abs(b.y - c.y), 1)
    }
}
