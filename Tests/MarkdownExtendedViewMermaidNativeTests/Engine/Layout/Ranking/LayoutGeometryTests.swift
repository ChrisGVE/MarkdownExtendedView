// LayoutGeometryTests.swift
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

/// Tests what moves or measures a whole layout: bounds, margin, mirroring and the
/// preferred width-to-height ratio.
final class LayoutGeometryTests: XCTestCase {

    private struct GeometryCase: Decodable {
        var name: String
        var call: String
        var direction: String?
        var ratio: Float?
        var before: RecordedGeometry
        var after: RecordedGeometry?
        var bounds: RankingFixtures.Point?
        var boundsWithoutEdges: RankingFixtures.Point?
    }

    private func forEachCase(
        of call: String, atLeast count: Int, _ body: (GeometryCase, inout Layout) throws -> Void
    ) throws {
        let cases = try RankingFixtures.cases(GeometryCase.self, "geometries")
            .filter { $0.call == call }
        XCTAssertGreaterThanOrEqual(cases.count, count)
        for entry in cases {
            var layout = entry.before.layout
            try body(entry, &layout)
            if let after = entry.after?.layout {
                XCTAssertEqual(layout.nodes, after.nodes, entry.name)
                XCTAssertEqual(layout.edges, after.edges, entry.name)
                XCTAssertEqual(layout.subgraphs, after.subgraphs, entry.name)
                XCTAssertEqual(layout.diagram, after.diagram, entry.name)
            }
        }
    }

    func testBoundsMatchTheRustRenderer() throws {
        try forEachCase(of: "bounds", atLeast: 16) { entry, layout in
            let bounds = LayoutBounds.boundsWithEdges(
                nodes: layout.nodes, subgraphs: layout.subgraphs, edges: layout.edges
            )
            XCTAssertEqual(point(bounds), entry.bounds, entry.name)
            let inner = LayoutBounds.boundsWithoutPadding(
                nodes: layout.nodes, subgraphs: layout.subgraphs
            )
            XCTAssertEqual(point(inner), entry.boundsWithoutEdges, entry.name)
        }
    }

    func testMirroringMatchesTheRustRenderer() throws {
        try forEachCase(of: "mirror", atLeast: 16) { entry, layout in
            let name = try XCTUnwrap(entry.direction)
            DirectionMirror.applyDirectionMirror(
                try RankingFixtures.value(name, of: RankingFixtures.directions),
                nodes: &layout.nodes, edges: &layout.edges, subgraphs: &layout.subgraphs
            )
        }
    }

    func testNormalizingMatchesTheRustRenderer() throws {
        try forEachCase(of: "normalize", atLeast: 32) { _, layout in
            LayoutBounds.normalizeLayout(
                nodes: &layout.nodes, edges: &layout.edges, subgraphs: &layout.subgraphs
            )
        }
    }

    func testPreferredRatioMatchesTheRustRenderer() throws {
        try forEachCase(of: "aspect", atLeast: 16) { entry, layout in
            var config = LayoutConfig()
            config.preferredAspectRatio = entry.ratio
            PreferredAspectRatio.applyPreferredAspectRatioLayout(&layout, config: config)
            XCTAssertEqual(point((layout.width, layout.height)), entry.bounds, entry.name)
        }
    }

    func testPreferredRatioLeavesOtherKindsAlone() {
        var layout = Layout(
            kind: .pie, nodes: SortedMap(), edges: [], subgraphs: [], width: 5, height: 6,
            diagram: .pie(
                PieData(slices: [], legend: [], center: LayoutPoint(x: 1, y: 1), radius: 1)
            )
        )
        let before = layout
        var config = LayoutConfig()
        config.preferredAspectRatio = 2
        PreferredAspectRatio.applyPreferredAspectRatioLayout(&layout, config: config)
        XCTAssertEqual(layout, before)
    }

    func testDirectionAxis() {
        XCTAssertEqual(RankingFixtures.directions.map(\.isHorizontal), [false, true, false, true])
    }

    private func point(_ pair: (Float, Float)) -> RankingFixtures.Point {
        RankingFixtures.Point(x: pair.0, y: pair.1)
    }
}

/// The positions and sizes of a recorded layout.
private struct RecordedGeometry: Decodable {
    struct Edge: Decodable {
        var points: [RankingFixtures.Point]
        var label: RankingFixtures.Point?
        var start: RankingFixtures.Point?
        var end: RankingFixtures.Point?
    }

    struct Subgraph: Decodable {
        var label: String
        var stroke: String?
        var fill: String?
        var x: Float
        var y: Float
        var width: Float
        var height: Float
    }

    struct Note: Decodable {
        var x: Float
        var y: Float
        var width: Float
        var height: Float
    }

    var nodes: [RankingFixtures.RecordedNode]
    var edges: [Edge]
    var subgraphs: [Subgraph]
    var notes: [Note]

    var layout: Layout {
        Layout(
            kind: .state, nodes: RankingFixtures.nodes(nodes), edges: edges.map(edge),
            subgraphs: subgraphs.map(subgraph), width: 5, height: 6,
            diagram: .graph(stateNotes: notes.map(note))
        )
    }

    private static let emptyLabel = TextBlock(lines: [], width: 0, height: 0)

    private func edge(_ edge: Edge) -> EdgeLayout {
        func point(_ point: RankingFixtures.Point) -> LayoutPoint {
            LayoutPoint(x: point.x, y: point.y)
        }
        return EdgeLayout(
            from: "a", to: "b", labelAnchor: edge.label.map(point),
            startLabelAnchor: edge.start.map(point), endLabelAnchor: edge.end.map(point),
            points: edge.points.map(point), directed: true, arrowStart: false, arrowEnd: true,
            style: .solid, overrideStyle: EdgeStyleOverride()
        )
    }

    private func subgraph(_ subgraph: Subgraph) -> SubgraphLayout {
        SubgraphLayout(
            label: subgraph.label, labelBlock: Self.emptyLabel, nodes: [], x: subgraph.x,
            y: subgraph.y, width: subgraph.width, height: subgraph.height,
            style: NodeStyle(fill: subgraph.fill, stroke: subgraph.stroke)
        )
    }

    private func note(_ note: Note) -> StateNoteLayout {
        StateNoteLayout(
            x: note.x, y: note.y, width: note.width, height: note.height,
            label: Self.emptyLabel, position: .leftOf, target: "n0"
        )
    }
}
