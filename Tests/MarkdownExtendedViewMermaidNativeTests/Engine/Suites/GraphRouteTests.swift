// GraphRouteTests.swift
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

/// The tests that the Rust renderer keeps next to its layout function: how the edges of
/// complete diagrams run, and where their labels are.
final class GraphRouteTests: XCTestCase {

    /// Whether `edge` runs through its own label, with the comparison the router uses.
    private func runsThroughItsLabel(_ edge: EdgeLayout, line: UInt = #line) throws -> Bool {
        let label = try XCTUnwrap(LayoutChecks.labelRect(of: edge), "no label", line: line)
        return zip(edge.points, edge.points.dropFirst()).contains {
            Routing.segmentIntersectsRect(from: $0, to: $1, label)
        }
    }

    private func text(of edge: EdgeLayout) -> String {
        edge.label?.lines.joined(separator: " ") ?? ""
    }

    // MARK: A flowchart with a cycle

    /// Several tests look at the same layout.
    private static let cycles = Result {
        try RepositoryDiagrams.layout("comparison_sources/flowchart_cycles")
    }

    func testCanBeDrawn() throws {
        try LayoutChecks.assertDrawable(Self.cycles.get(), "comparison_sources/flowchart_cycles")
    }

    /// Edges that lead forward are straight, so they have no bends either.
    func testEdgesOfACycleThatLeadForwardAreStraight() throws {
        let layout = try Self.cycles.get()
        for (from, to) in [("A", "B"), ("B", "C"), ("C", "D"), ("D", "E")] {
            let points = try layout.edge(from, to).points
            XCTAssertEqual(points.count, 2, "\(from)->\(to): \(points)")
            XCTAssertLessThanOrEqual(Routing.pathBendCount(points), 3)
        }
    }

    func testEdgeThatLeadsBackUsesTheSidesOfItsNodes() throws {
        let points = try Self.cycles.get().edge("D", "B").points
        guard points.count >= 3 else { return XCTFail("no bend: \(points)") }
        XCTAssertEqual(points[1].y, points[0].y, accuracy: 1)
        XCTAssertEqual(points[points.count - 1].y, points[points.count - 2].y, accuracy: 1)
    }

    func testSubgraphHasRoomForItsTitleAndAnEdgeThatLeadsBack() throws {
        let layout = try Self.cycles.get()
        let group = try XCTUnwrap(layout.subgraphs.first { $0.label == "LoopBlock" })
        let nodes = group.nodes.compactMap { layout.nodes[$0] }
        let top = try XCTUnwrap(nodes.map(\.y).min())
        let bottom = try XCTUnwrap(nodes.map { $0.y + $0.height }.max())
        XCTAssertGreaterThanOrEqual(top - group.y, 40)
        XCTAssertGreaterThanOrEqual(group.y + group.height - bottom, 40)
    }

    func testEdgeIntoTheSubgraphIsVertical() throws {
        let points = try Self.cycles.get().edge("E", "F").points
        guard points.count == 2 else { return XCTFail("not straight: \(points)") }
        XCTAssertEqual(points[0].x, points[1].x, accuracy: 1)
    }

    func testEdgesOfASmallCycleGoAroundTheOtherNode() throws {
        let layout = try RepositoryDiagrams.layout(of: "flowchart LR\nA --> B\nB --> C\nC --> A\n")
        for edge in layout.edges {
            XCTAssertFalse(
                PathCleanup.pathHitsNonEndpointNodes(
                    edge.points, fromId: edge.from, toId: edge.to, nodes: layout.nodes
                ), "\(edge.from)->\(edge.to)"
            )
        }
    }

    // MARK: A flowchart with many edges

    func testEdgesOfADenseFlowchartAreShortAndDoNotCross() throws {
        let name = "comparison_sources/flowchart_dense"
        let layout = try RepositoryDiagrams.layout(name)
        try LayoutChecks.assertDrawable(layout, name)
        let middle = try layout.edge("B", "E").points
        let far = try layout.edge("D", "H").points
        for (a, b) in zip(middle, middle.dropFirst()) {
            for (c, d) in zip(far, far.dropFirst()) {
                XCTAssertFalse(Routing.segmentsIntersect(a, b, c, d), "B->E crosses D->H")
            }
        }
        let length = zip(middle, middle.dropFirst()).reduce(Float(0)) { sum, ends in
            let (dx, dy) = (ends.1.x - ends.0.x, ends.1.y - ends.0.y)
            return sum + (dx * dx + dy * dy).squareRoot()
        }
        let (start, end) = (try XCTUnwrap(middle.first), try XCTUnwrap(middle.last))
        let direct = abs(end.x - start.x) + abs(end.y - start.y)
        XCTAssertGreaterThan(direct, 0)
        XCTAssertLessThanOrEqual(length / direct, 2.5)
    }

    // MARK: A flowchart with long labels

    private func hasStepBack(_ points: [LayoutPoint]) -> Bool {
        zip(points, zip(points.dropFirst(), points.dropFirst(2))).contains { a, rest in
            let (b, c) = rest
            let sameX = abs(a.x - b.x) <= 1 && abs(b.x - c.x) <= 1
            let sameY = abs(a.y - b.y) <= 1 && abs(b.y - c.y) <= 1
            guard points.count >= 4, sameX || sameY else { return false }
            let first = sameX ? b.y - a.y : b.x - a.x
            let second = sameX ? c.y - b.y : c.x - b.x
            return abs(first) > 1 && abs(second) > 1 && first.sign != second.sign
        }
    }

    func testEdgesWithLongLabelsRunDirectlyAndAroundThem() throws {
        let name = "comparison_sources/flowchart_opaque"
        let layout = try RepositoryDiagrams.layout(name)
        try LayoutChecks.assertDrawable(layout, name)
        let challenge = try XCTUnwrap(layout.edges.first {
            $0.from == "Baldr" && $0.to == "Forseti" && text(of: $0) == "4. Sends challenge"
        })
        XCTAssertFalse(hasStepBack(challenge.points), "\(challenge.points)")
        let check = try XCTUnwrap(layout.edges.first {
            $0.from == "Forseti" && $0.to == "Baldr" && text(of: $0).contains("Check connectivity")
        })
        XCTAssertFalse(try runsThroughItsLabel(check))
    }

    // MARK: Labels

    func testLabelsOfAnEntityDiagramStayAtTheirEdges() throws {
        let name = "comparison_sources/er_blog"
        let layout = try RepositoryDiagrams.layout(name)
        try LayoutChecks.assertDrawable(layout, name)
        let labeled = layout.edges.filter { $0.label != nil && $0.labelAnchor != nil }
        XCTAssertFalse(labeled.isEmpty)
        for edge in labeled {
            let anchor = try XCTUnwrap(edge.labelAnchor)
            XCTAssertLessThanOrEqual(
                Routing.polylineDistance(points: edge.points, to: anchor), 12, "\(edge.from)->\(edge.to)"
            )
        }
    }

    func testEdgesOfACycleGoAroundTheirLabels() throws {
        let layout = try RepositoryDiagrams.layout(of: """
            flowchart LR
                A[Client] -->|Request payload| B[Gateway]
                B -->|Route lookup| C[Service]
                C -->|Response body| A
            """)
        let labeled = layout.edges.filter { $0.label != nil && $0.labelAnchor != nil }
        XCTAssertFalse(labeled.isEmpty)
        for edge in labeled {
            XCTAssertFalse(try runsThroughItsLabel(edge), "\(edge.from)->\(edge.to)")
        }
    }
}
