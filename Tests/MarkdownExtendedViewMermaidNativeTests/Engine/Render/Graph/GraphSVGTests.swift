// GraphSVGTests.swift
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

/// Details of the drawing of graphs that the recorded diagrams do not reach.
final class GraphSVGTests: XCTestCase {
    private let theme = Theme.modern
    private let config = LayoutConfig()

    private func render(_ layout: Layout) throws -> String {
        try GraphSVG.render(layout, theme: theme, config: config)
    }

    private func layout(
        _ kind: DiagramKind = .flowchart, nodes: [NodeLayout] = [], edges: [EdgeLayout] = [],
        subgraphs: [SubgraphLayout] = [], diagram: DiagramData = .graph(stateNotes: [])
    ) -> Layout {
        var map = SortedMap<String, NodeLayout>()
        for node in nodes { map[node.id] = node }
        return Layout(
            kind: kind, nodes: map, edges: edges, subgraphs: subgraphs, width: 200, height: 100, diagram: diagram
        )
    }

    private func node(_ id: String = "A", _ shape: NodeShape = .rectangle, label: String = "Alpha") -> NodeLayout {
        NodeLayout(
            id: id, x: 10, y: 20, width: 100, height: 60,
            label: TextBlock(lines: [label], width: 10, height: 10), shape: shape, style: NodeStyle(), hidden: false
        )
    }

    // MARK: - Cases from the tests of the Rust renderer

    func testElementsOfAnEdgeShareAnIdentifier() throws {
        var edge = RenderFixtures.edge(stroke: nil)
        edge.points = [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 90, y: 0)]
        edge.label = TextBlock(lines: ["go"], width: 20, height: 24)
        edge.labelAnchor = LayoutPoint(x: 45, y: 0)
        let svg = try render(layout(nodes: [node()], edges: [edge]))
        XCTAssertTrue(svg.hasPrefix("<svg"))
        XCTAssertTrue(svg.contains("Alpha"))
        XCTAssertTrue(svg.contains("id=\"edge-0\""))
        XCTAssertTrue(svg.contains("data-edge-id=\"edge-0\""))
        XCTAssertTrue(svg.contains("data-label-kind=\"center\""))
    }

    func testArrowheadsPointIntoTheNearestSide() {
        let expected: [(x: Float, y: Float, angle: Float?)] = [
            (10, 50, 0), (110, 50, 180), (60, 20, 90), (60, 80, -90),
            // Corners, a point too far from every side, and both sides of that limit.
            (10, 20, 0), (110, 80, 180), (60, 50, nil), (-15, 50, 0), (-15.1, 50, nil), (.nan, 21, nil),
        ]
        for (x, y, angle) in expected {
            let point = LayoutPoint(x: x, y: y)
            XCTAssertEqual(GraphSVGWriter.flowchartEndpointArrowAngle(at: point, of: node()), angle, "\(x) \(y)")
        }
        var hidden = node()
        hidden.hidden = true
        XCTAssertNil(GraphSVGWriter.flowchartEndpointArrowAngle(at: LayoutPoint(x: 10, y: 50), of: hidden))
    }

    func testMindmapNodesCanHaveSquareCorners() throws {
        var config = LayoutConfig()
        config.mindmap.defaultCornerRadius = 0
        let shape = node("mindmap-child", .mindmapDefault)
        let markup = try SVGNodeShapes.outline(of: shape, theme: theme, config: config).finished()
        XCTAssertTrue(markup.contains("q0,-0.00 0.00,-0.00"), markup)
        XCTAssertTrue(markup.contains("h100.00"), markup)
    }

    // MARK: - Styles

    /// The Rust renderer writes such a width as it is, and a browser then ignores it.
    func testWidthsThatAreNoneCountAsUnset() throws {
        for width in [Float.infinity, -.infinity, .nan, -1] {
            var styled = node()
            styled.style.strokeWidth = width
            var edge = RenderFixtures.edge(stroke: nil)
            edge.points = [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 90, y: 0)]
            var styledEdge = edge
            styledEdge.overrideStyle.strokeWidth = width
            for kind in [DiagramKind.flowchart, .er] {
                XCTAssertEqual(
                    try render(layout(kind, nodes: [styled], edges: [styledEdge])),
                    try render(layout(kind, nodes: [node()], edges: [edge])), "\(kind) \(width)"
                )
            }
        }
        var bare = node()
        bare.style.strokeWidth = 0
        XCTAssertTrue(try render(layout(nodes: [bare])).contains("stroke-width=\"0\""))
    }

    func testNoBackgroundForLabelsWithoutAColourForIt() throws {
        var edge = RenderFixtures.edge(stroke: nil)
        edge.points = [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 90, y: 0)]
        edge.label = TextBlock(lines: ["go"], width: 20, height: 24)
        edge.labelAnchor = LayoutPoint(x: 45, y: 0)
        var theme = theme
        let layout = layout(edges: [edge])
        let background = "<rect data-edge-id"
        XCTAssertTrue(try GraphSVG.render(layout, theme: theme, config: config).contains(background))
        theme.edgeLabelBackground = "none"
        XCTAssertFalse(try GraphSVG.render(layout, theme: theme, config: config).contains(background))
    }

    // MARK: - Failures

    func testOtherKindsAreRefused() {
        let layouts = [
            layout(.pie, diagram: RenderFixtures.pie), layout(.mindmap),
            layout(.class, diagram: RenderFixtures.pie),
        ]
        for layout in layouts {
            XCTAssertThrowsError(try render(layout)) { error in
                XCTAssertEqual(error as? MermaidError, .unsupported(layout.kind))
            }
        }
    }

    func testNumbersThatAreNotFiniteFail() {
        var broken = node()
        broken.x = .nan
        XCTAssertThrowsError(try render(layout(nodes: [broken]))) { error in
            guard case .internalFailure = error as? MermaidError else { return XCTFail("\(error)") }
        }
    }

    func testStopsWhenTheTaskIsCancelled() async {
        let layout = layout(nodes: [node()])
        let task = Task { () -> String in
            withUnsafeCurrentTask { $0?.cancel() }
            return try GraphSVG.render(layout, theme: .modern, config: LayoutConfig())
        }
        switch await task.result {
        case .success: XCTFail("the document was written")
        case let .failure(error): XCTAssertTrue(error is CancellationError, "\(error)")
        }
    }
}
