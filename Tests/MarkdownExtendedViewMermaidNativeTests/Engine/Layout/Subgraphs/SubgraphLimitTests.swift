// SubgraphLimitTests.swift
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

/// Tests the passes with large, cancelled and malformed diagrams.
final class SubgraphLimitTests: XCTestCase {
    private static let nestingDepth = 300

    /// Many subgraphs, each inside the one before.
    private func nested() -> SmallDiagram {
        var diagram = SmallDiagram()
        let ids = (0..<Self.nestingDepth).map { "n\($0)" }
        for (index, id) in ids.enumerated() {
            diagram.add(id, x: 0, y: Float(index))
            diagram.graph.subgraphs.append(
                Subgraph(id: "s\(index)", label: "", nodes: Array(ids[index...]))
            )
        }
        return diagram
    }

    func testDeepNestingNeedsNoDeepStack() throws {
        let diagram = nested()
        let tree = try SubgraphTree(diagram.graph)
        XCTAssertEqual(tree.topLevel, [0])
        XCTAssertEqual(tree.outerFirst(), Array(0..<Self.nestingDepth))
        XCTAssertEqual(tree.depths(), Array(0..<Self.nestingDepth))
        XCTAssertFalse(tree.areSiblings(0, Self.nestingDepth - 1))
        XCTAssertFalse(tree.areSiblings(Self.nestingDepth - 1, 0))

        // Each box is at least 12 wider on both sides than the one inside it.
        let boxes = try Subgraphs.buildSubgraphLayouts(
            diagram.graph, nodes: diagram.nodes, theme: .modern, config: LayoutConfig()
        )
        XCTAssertEqual(boxes.count, Self.nestingDepth)
        XCTAssertGreaterThan(
            try XCTUnwrap(boxes.first).width, Float(Self.nestingDepth - 1) * 24
        )
    }

    func testCancelledTaskStops() async throws {
        let (graph, nodes) = (nested().graph, nested().nodes)
        let task = Task { () -> Bool in
            withUnsafeCurrentTask { $0?.cancel() }
            var moved = nodes
            let config = LayoutConfig()
            let passes: [() throws -> Void] = [
                { _ = try SubgraphTree(graph) },
                { _ = try Subgraphs.buildSubgraphLayouts(
                    graph, nodes: nodes, theme: .modern, config: config
                ) },
                { try Subgraphs.applyStateSubgraphLayouts(
                    graph, nodes: &moved, config: config, skipping: []
                ) },
                { try SubgraphSpacing.compressLinearSubgraphs(
                    graph, nodes: &moved, config: config
                ) },
            ]
            return passes.allSatisfy { pass in
                do { try pass() } catch { return error is CancellationError }
                return false
            }
        }
        let allStopped = await task.value
        XCTAssertTrue(allStopped)
    }

    /// Positions that cannot be ordered must not stop the passes.
    func testNodesWithoutAPosition() throws {
        for kind in [DiagramKind.flowchart, .state, .class] {
            var diagram = SmallDiagram()
            diagram.graph.kind = kind
            diagram.add("A", x: .nan, y: .infinity)
            diagram.add("B", x: 0, y: .nan)
            diagram.add("C", x: -.infinity, y: 3)
            diagram.graph.subgraphs = ["A", "B", "C"].map {
                Subgraph(label: "\($0)s", nodes: [$0])
            }
            try Subgraphs.applySubgraphNodeLayoutPasses(
                diagram.graph, nodes: &diagram.nodes, config: LayoutConfig(),
                anchoredIndices: [], anchorInfo: [:]
            )
            try SubgraphSpacing.separateSiblingSubgraphs(
                diagram.graph, nodes: &diagram.nodes, theme: .modern, config: LayoutConfig()
            )
            _ = try Subgraphs.buildSubgraphLayouts(
                diagram.graph, nodes: diagram.nodes, theme: .modern, config: LayoutConfig()
            )
            XCTAssertEqual(diagram.nodes.count, 3)
        }
    }
}
