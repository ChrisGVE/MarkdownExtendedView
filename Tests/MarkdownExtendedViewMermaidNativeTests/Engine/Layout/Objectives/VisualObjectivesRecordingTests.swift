// VisualObjectivesRecordingTests.swift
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

/// Repeats the recorded passes of the visual objectives and compares every position with
/// that of the Rust renderer, exactly.
final class VisualObjectivesRecordingTests: XCTestCase {

    private func forEachCase(
        named prefixes: [String], atLeast count: Int, _ body: (RecordedObjectives) throws -> Void
    ) throws {
        let cases = try ObjectiveRecordings.cases(RecordedObjectives.self, "objectives")
            .filter { entry in prefixes.contains(where: entry.name.hasPrefix) }
        XCTAssertGreaterThanOrEqual(cases.count, count)
        for entry in cases { try body(entry) }
    }

    /// Run the passes of `entry` one by one, then all together.
    private func assertPassesMatch(_ entry: RecordedObjectives) throws {
        let graph = try entry.graph()
        let edges = (entry.layoutEdges ?? entry.edges).map(\.edge)
        let theme = ObjectiveRecordings.theme(fontSize: entry.fontSize)
        let config = entry.config
        var expected = entry.nodeLayouts
        var boxes = NodeBoxes(expected)

        func assertPass(_ stage: Int, _ pass: (inout NodeBoxes) throws -> Void) throws {
            try pass(&boxes)
            for move in entry.stages[stage] {
                let id = expected.keys[Int(move[0])]
                expected[id]?.x = move[1]
                expected[id]?.y = move[2]
            }
            let positions = boxes.boxes.map { LayoutPoint($0.rect.x, $0.rect.y) }
            let expectedPositions = expected.values.map { LayoutPoint($0.x, $0.y) }
            XCTAssertEqual(positions, expectedPositions, "\(entry.name), pass \(stage)")
        }

        if entry.enabled {
            try assertPass(0) {
                try VisualObjectives.compactLargeFlowchartWhitespace(
                    graph: graph, nodes: &$0, config: config
                )
            }
            try assertPass(1) {
                try VisualObjectives.relaxEdgeSpanConstraints(
                    graph: graph, layoutEdges: edges, nodes: &$0, theme: theme, config: config
                )
            }
            try assertPass(2) {
                try VisualObjectives.rebalanceTopLevelSubgraphsAspect(
                    graph: graph, nodes: &$0, config: config
                )
            }
            XCTAssertEqual(
                try VisualObjectives.hasVisibleNodeOverlap(boxes), entry.overlap, entry.name
            )
            try assertPass(3) {
                guard try VisualObjectives.needsOverlapPass(kind: graph.kind, nodes: $0) else {
                    return
                }
                try VisualObjectives.resolveNodeOverlaps(graph: graph, nodes: &$0, config: config)
            }
        }

        var nodes = entry.nodeLayouts
        try VisualObjectives.applyVisualObjectives(
            graph: graph, layoutEdges: edges, nodes: &nodes, theme: theme, config: config
        )
        XCTAssertEqual(nodes, expected, entry.name)
    }

    func testDiagramsMatchTheRustRenderer() throws {
        try forEachCase(
            named: ["flowchart/", "class/", "state/", "er/", "generated/"], atLeast: 32,
            assertPassesMatch
        )
    }

    func testCrowdedNodesMatchTheRustRenderer() throws {
        try forEachCase(named: ["crowd "], atLeast: 72, assertPassesMatch)
    }

    func testSpecialSituationsMatchTheRustRenderer() throws {
        try forEachCase(named: ["special "], atLeast: 8, assertPassesMatch)
    }

    func testWideFlowchartsMatchTheRustRenderer() throws {
        try forEachCase(named: ["wide "], atLeast: 13, assertPassesMatch)
    }

    func testLinesOfSubgraphsMatchTheRustRenderer() throws {
        try forEachCase(named: ["chain "], atLeast: 9, assertPassesMatch)
    }
}
