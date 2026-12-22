// SVGDocumentTests.swift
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

final class SVGDocumentTests: XCTestCase {
    private struct Shell {
        let layout: Layout
        var config = RenderFixtures.config
        var dimensions: SVGCanvas.Size?
    }

    func testDocumentsOfEdgeDiagramsMatchRust() throws {
        var linked = RenderFixtures.layout(.flowchart, width: 640, height: 480)
        linked.nodes["A"] = linkedNode
        try assertMatchRust([
            "flowchart": Shell(layout: RenderFixtures.layout(.flowchart, width: 640.4, height: 480)),
            "state": Shell(layout: RenderFixtures.layout(.state, width: 0.2, height: -5)),
            "class": Shell(layout: RenderFixtures.layout(.class, width: 200, height: 100)),
            "er": Shell(layout: RenderFixtures.layout(.er, width: 200, height: 100)),
            "sequence": Shell(
                layout: RenderFixtures.layout(.sequence, RenderFixtures.sequence(), width: 321, height: 100.7)
            ),
            "linked": Shell(layout: linked),
            "sequence linked": Shell(layout: RenderFixtures.layout(
                .sequence, RenderFixtures.sequence(footboxes: [linkedNode]), width: 100, height: 50
            )),
        ])
    }

    func testDisplaySizesMatchRust() throws {
        let flowchart = RenderFixtures.layout(.flowchart, width: 640, height: 480)
        let mindmap = RenderFixtures.layout(.mindmap, width: 640, height: 480)
        let pie = RenderFixtures.layout(.pie, RenderFixtures.pie, width: 500.1234, height: 360)
        let size = SVGCanvas.Size(width: 1024.5, height: 768)
        let invalid = SVGCanvas.Size(width: .nan, height: 768)
        try assertMatchRust([
            "ratio": Shell(layout: flowchart, config: withRatio),
            "ratio dimensions": Shell(layout: flowchart, config: withRatio, dimensions: size),
            "dimensions": Shell(layout: mindmap, dimensions: size),
            "bad dimensions": Shell(layout: flowchart, dimensions: invalid),
            "pie": Shell(layout: pie),
            "pie ratio": Shell(layout: pie, config: withRatio),
            "pie fixed": Shell(layout: pie, config: withFixedSizes),
        ])
    }

    func testCanvasesOfOtherKindsMatchRust() throws {
        let empty = RenderFixtures.layout(.mindmap, width: 9, height: 9)
        var mindmap = empty
        mindmap.nodes["A"] = RenderFixtures.node("A")
        mindmap.nodes["A"]?.x = -33.3
        mindmap.nodes["A"]?.y = 12
        mindmap.nodes["B"] = RenderFixtures.node("B")
        func gitGraph(_ x: Float, _ y: Float) -> Layout {
            RenderFixtures.layout(.gitGraph, RenderFixtures.gitGraph(offsetX: x, offsetY: y), width: 310, height: 130)
        }
        var error = Layout.pieError(for: Graph(kind: .pie), config: RenderFixtures.config)
        error.edges = empty.edges
        try assertMatchRust([
            "mindmap empty": Shell(layout: empty),
            "mindmap": Shell(layout: mindmap),
            "mindmap fixed": Shell(layout: mindmap, config: withFixedSizes),
            "gitgraph": Shell(layout: gitGraph(60.5, -3.25)),
            "gitgraph fixed": Shell(layout: gitGraph(0, 0), config: withFixedSizes),
            "error": Shell(layout: error),
            "error ratio": Shell(layout: error, config: withRatio),
        ])
    }

    func testSizeExtensionMatchesRust() throws {
        let cases: [(Float, Float, Float?)] = [
            (0, 0.5, nil), (200, 100, 1), (100, 200, 1.5), (100, 50, 2), (100, 50, -1),
            (100, 50, .nan), (333, 77.7, 0.3333333), (.nan, 5, nil),
        ]
        let expected = try RenderGoldens.helpers()
        for (index, (width, height, ratio)) in cases.enumerated() {
            let size = SVGCanvas.Size(width: width, height: height).extended(toRatio: ratio)
            let text: SVGMarkup = "\(size.width) \(size.height)"
            XCTAssertEqual(try text.finished(), expected["fit \(index)"], "\(index)")
        }
    }

    func testErrorStyleMatchesRust() throws {
        XCTAssertEqual(
            try SVGStyle.errorPicture(theme: RenderFixtures.theme).finished(),
            try RenderGoldens.helpers()["error style"]
        )
    }

    func testDrawingStandsBetweenDefinitionsAndEnd() throws {
        let layout = RenderFixtures.layout(.class, width: 10, height: 10)
        let svg = try SVGDocument.render(layout, theme: RenderFixtures.theme, config: RenderFixtures.config) {
            "<path marker-end=\"\($0.reference(to: .dependencyEnd, color: "red"))\"/>"
        }
        XCTAssertTrue(svg.hasSuffix("</defs><path marker-end=\"url(#arrow-class-dep-1)\"/></svg>"), svg)
        XCTAssertTrue(svg.contains("<marker id=\"arrow-class-dep-1\""))
    }

    func testReferenceToUnknownColourUsesThemeColour() throws {
        let markers = SVGMarkers(
            layout: RenderFixtures.layout(.flowchart, width: 1, height: 1), theme: RenderFixtures.theme
        )
        XCTAssertEqual(try markers.reference(to: .arrowEnd, color: "pink").finished(), "url(#arrow-0)")
    }

    /// The document passes the check that every SVG goes through before display, and
    /// its size can be read back.
    func testDocumentSurvivesSanitizingAndSizing() throws {
        let graph = RenderFixtures.gitGraph(offsetX: 5, offsetY: 6)
        let layout = RenderFixtures.layout(.gitGraph, graph, width: 1, height: 1)
        let svg = try SVGDocument.render(layout, theme: RenderFixtures.theme, config: RenderFixtures.config) { _ in "" }
        XCTAssertEqual(SVGSanitizer.sanitize(svg), svg)
        XCTAssertEqual(SVGSizing.intrinsicSize(fromSVG: svg), SVGIntrinsicSize(width: 300.55, height: 120))
    }

    func testNonFiniteSizeIsAnError() {
        let layout = RenderFixtures.layout(.flowchart, width: .infinity, height: 1)
        XCTAssertThrowsError(
            try SVGDocument.render(layout, theme: RenderFixtures.theme, config: RenderFixtures.config) { _ in "" }
        )
    }

    // MARK: - Helpers

    private var linkedNode: NodeLayout {
        var node = RenderFixtures.node("A")
        node.link = NodeLink(url: "#x")
        return node
    }

    private var withRatio: LayoutConfig {
        var config = RenderFixtures.config
        config.preferredAspectRatio = 1.7777778
        return config
    }

    private var withFixedSizes: LayoutConfig {
        var config = RenderFixtures.config
        config.pie.useMaxWidth = false
        config.mindmap.useMaxWidth = false
        config.gitgraph.useMaxWidth = false
        return config
    }

    /// Compare each document up to the end of its marker definitions.
    private func assertMatchRust(_ shells: [String: Shell]) throws {
        let expected = try RenderGoldens.helpers()
        for (name, shell) in shells {
            let svg = try SVGDocument.render(
                shell.layout, theme: RenderFixtures.theme, config: shell.config, dimensions: shell.dimensions
            ) { _ in "" }
            let golden = try XCTUnwrap(expected["shell \(name)"], name)
            XCTAssertEqual(svg, golden + "</svg>", name)
        }
    }
}
