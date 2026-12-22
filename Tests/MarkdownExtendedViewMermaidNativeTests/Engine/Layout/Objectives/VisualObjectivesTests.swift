// VisualObjectivesTests.swift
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

/// The tests of the Rust renderer for the visual objectives, and settings that it was not
/// recorded with.
final class VisualObjectivesTests: XCTestCase {

    // MARK: Tests of the Rust renderer

    /// A flowchart from left to right with the subgraphs `A`, `B` and `C`, `D`.
    private func twoSubgraphs() -> Graph {
        var graph = Graph()
        graph.direction = .leftRight
        for id in ["A", "B", "C", "D"] { graph.ensureNode(id, label: id, shape: .rectangle) }
        graph.subgraphs = [
            Subgraph(id: "left", label: "Left", nodes: ["A", "B"]),
            Subgraph(id: "right", label: "Right", nodes: ["C", "D"]),
        ]
        return graph
    }

    private func boxes(_ positions: [(id: String, x: Float, y: Float)]) -> NodeBoxes {
        var nodes = SortedMap<String, NodeLayout>()
        for (id, x, y) in positions {
            nodes[id] = .plain(id: id, LayoutRect(x, y, 60, 36), label: .sized(20, 16))
        }
        return NodeBoxes(nodes)
    }

    func testMakingRoomForALabelMovesASubgraphAsAWhole() throws {
        let graph = twoSubgraphs()
        var edge = RankingFixtures.edge("A", "C")
        edge.label = "cross subgraph request payload"
        var nodes = boxes([("A", 0, 0), ("B", 90, 0), ("C", 110, 0), ("D", 200, 0)])

        try VisualObjectives.relaxEdgeSpanConstraints(
            graph: graph, layoutEdges: [edge], nodes: &nodes, theme: .modern,
            config: LayoutConfig()
        )

        let x = nodes.boxes.map(\.rect.x)
        XCTAssertGreaterThan(x[2], 110)
        XCTAssertEqual(x[3] - x[2], 90, accuracy: 0.1)
        XCTAssertEqual(x[1] - x[0], 90, accuracy: 0.1)
    }

    func testResolvingAnOverlapMovesASubgraphAsAWhole() throws {
        var nodes = boxes([("A", 0, 0), ("B", 90, 0), ("C", 90, 12), ("D", 180, 12)])

        try VisualObjectives.resolveNodeOverlaps(
            graph: twoSubgraphs(), nodes: &nodes, config: LayoutConfig()
        )

        let y = nodes.boxes.map(\.rect.y)
        XCTAssertGreaterThan(y[2], 12)
        XCTAssertEqual(y[3] - y[2], 0, accuracy: 0.1)
        XCTAssertEqual(y[1] - y[0], 0, accuracy: 0.1)
    }

    func testCompactingAWideFlowchartMakesItShorter() throws {
        var graph = Graph()
        graph.direction = .leftRight
        for index in 0..<16 {
            graph.edges.append(RankingFixtures.edge("N\(index)", "N\((index + 1) % 16)"))
        }
        for index in 0..<8 {
            graph.edges.append(RankingFixtures.edge("N\(index)", "N\(index + 8)"))
        }
        var positions: [(id: String, x: Float, y: Float)] = []
        for index in 0..<16 {
            let (row, column) = index.quotientAndRemainder(dividingBy: 8)
            positions.append(("N\(index)", 24 + Float(column) * 140, 16 + Float(row) * 110))
        }
        var nodes = boxes(positions)
        let before = nodes.boxes.map(\.rect)
        var config = LayoutConfig()
        config.flowchart.objective.maxAspectRatio = 4

        try VisualObjectives.compactLargeFlowchartWhitespace(
            graph: graph, nodes: &nodes, config: config
        )

        let after = nodes.boxes.map(\.rect)
        func length(_ rects: [LayoutRect]) -> Float {
            let starts = rects.map(\.x)
            return (starts.max() ?? 0) - (starts.min() ?? 0)
        }
        XCTAssertLessThan(length(after) + 1e-3, length(before))
        XCTAssertEqual(after.map(\.y), before.map(\.y))
    }

    // MARK: Extreme settings

    /// A source can set the spacing to any number. The positions are then of no use, but
    /// nothing may trap.
    func testNoSpacingStopsThePasses() throws {
        let cases = try ObjectiveRecordings.cases(RecordedObjectives.self, "objectives")
        let values: [Float] = [.infinity, .greatestFiniteMagnitude, -1e30, .nan]
        for entry in cases.filter({ !$0.name.contains("/") }) {
            for value in values {
                var config = entry.config
                config.nodeSpacing = value
                config.rankSpacing = value
                var nodes = entry.nodeLayouts
                try VisualObjectives.applyVisualObjectives(
                    graph: try entry.graph(), layoutEdges: entry.edges.map(\.edge), nodes: &nodes,
                    theme: .modern, config: config
                )
                XCTAssertEqual(nodes.count, entry.nodes.count)
            }
        }
    }

    /// A line of one group cannot be wrapped, although the settings allow it.
    func testASingleGroupStaysInPlace() throws {
        var graph = Graph()
        let ids = (0..<120).map { "n\($0)" }
        for id in ids { graph.ensureNode(id) }
        graph.subgraphs = [
            Subgraph(label: "All", nodes: ids), Subgraph(label: "None", nodes: ["missing"]),
        ]
        var config = LayoutConfig()
        config.flowchart.objective.wrapMinGroups = 1
        var nodes = boxes(ids.enumerated().map { ($0.element, 0, Float($0.offset) * 50) })
        let before = nodes.boxes.map(\.rect)
        try VisualObjectives.rebalanceTopLevelSubgraphsAspect(
            graph: graph, nodes: &nodes, config: config
        )
        XCTAssertEqual(nodes.boxes.map(\.rect), before)
    }

    func testSaturatedConversion() {
        let values: [Float] = [.nan, .infinity, -.infinity, 1e30, -1e30, 2.75, -2.75]
        XCTAssertEqual(
            values.map { VisualObjectives.saturated($0) as Int32 },
            [0, .max, .min, .max, .min, 2, -2]
        )
    }

    func testPassesStopWhenTheTaskIsCancelled() async {
        let graph = twoSubgraphs()
        let nodes = boxes([("A", 0, 0), ("B", 90, 0), ("C", 90, 12), ("D", 180, 12)])
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            var nodes = nodes
            try VisualObjectives.resolveNodeOverlaps(
                graph: graph, nodes: &nodes, config: LayoutConfig()
            )
        }
        let result = await task.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError) }
    }
}
