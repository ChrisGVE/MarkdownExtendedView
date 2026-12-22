// GraphFinalizationTests.swift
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

/// Compares finished layouts with those of the Rust renderer, exactly.
final class GraphFinalizationTests: XCTestCase {

    private struct FinalizedCase: Decodable {
        struct Note: Decodable {
            var position: String
            var target: String
            var label: String
        }

        var name: String
        var direction: String
        var fontSize: Float
        var stateNotes: [Note]
        var before: RecordedGraphLayout
        var after: RecordedGraphLayout
    }

    private struct BoundsCase: Decodable {
        var name: String
        var before: RecordedGraphLayout
        var after: RecordedGraphLayout
    }

    private struct NormalizedCase: Decodable {
        struct Nodes: Decodable, Equatable {
            /// Id and label of each node.
            var nodes: [[String]]
            var order: [Int]
        }

        var name: String
        var before: Nodes
        var edges: [[String]]
        var after: Nodes
    }

    func testFinishedLayoutsMatchTheRustRenderer() throws {
        let cases = try ObjectiveRecordings.cases(FinalizedCase.self, "finalized")
        XCTAssertGreaterThanOrEqual(cases.count, 60)
        for entry in cases {
            let parts = try entry.before.layout()
            var graph = Graph()
            graph.kind = parts.kind
            graph.direction = try ObjectiveRecordings.direction(entry.direction)
            graph.stateNotes = try entry.stateNotes.map {
                StateNote(
                    position: try ObjectiveRecordings.notePosition($0.position),
                    target: $0.target, label: $0.label
                )
            }
            let layout = try GraphFinalization.finalizeGraphLayout(
                graph: graph, nodes: parts.nodes, edges: parts.edges, subgraphs: parts.subgraphs,
                theme: ObjectiveRecordings.theme(fontSize: entry.fontSize), config: LayoutConfig()
            )
            XCTAssertEqual(layout, try entry.after.layout(), entry.name)
        }
    }

    func testRoomForLabelsMatchesTheRustRenderer() throws {
        let cases = try ObjectiveRecordings.cases(BoundsCase.self, "label-bounds")
        XCTAssertGreaterThanOrEqual(cases.count, 60)
        for entry in cases {
            var layout = try entry.before.layout()
            GraphLabelBounds.finalizeGraphLabelBounds(&layout)
            XCTAssertEqual(layout, try entry.after.layout(), entry.name)
        }
    }

    func testRoomForLabelsIsMadeInGraphsOnly() {
        var layout = Layout(
            kind: .pie, nodes: SortedMap(), edges: [.plain(points: [LayoutPoint(-5, -5)])],
            subgraphs: [], width: 5, height: 6,
            diagram: .pie(PieData(slices: [], legend: [], center: LayoutPoint(1, 1), radius: 1))
        )
        let before = layout
        GraphLabelBounds.finalizeGraphLabelBounds(&layout)
        XCTAssertEqual(layout, before)
    }

    func testMissingNodesAreAddedLikeInTheRustRenderer() throws {
        let cases = try ObjectiveRecordings.cases(NormalizedCase.self, "normalized")
        XCTAssertGreaterThanOrEqual(cases.count, 24)
        for entry in cases {
            var graph = Graph()
            for (index, node) in entry.before.nodes.enumerated() {
                graph.nodes[node[0]] = Node(id: node[0], label: node[1], shape: .rectangle)
                graph.nodeOrder[node[0]] = entry.before.order[index]
            }
            graph.edges = entry.edges.map { RankingFixtures.edge($0[0], $0[1]) }
            let after = GraphNormalization.normalizeGraphForLayout(graph)
            let nodes = NormalizedCase.Nodes(
                nodes: after.nodes.values.map { [$0.id, $0.label] },
                order: after.nodes.keys.compactMap { after.nodeOrder[$0] }
            )
            XCTAssertEqual(nodes, entry.after, entry.name)
            XCTAssertEqual(after.edges, graph.edges, entry.name)
        }
    }
}
