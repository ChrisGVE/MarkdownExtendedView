// SVGDisplayTests.swift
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

import CoreGraphics
import CoreText
import XCTest
@testable import MarkdownExtendedViewMermaidNative

/// Shows on images that SVGView draws the markup of the engine as intended.
///
/// Each case compares two pieces of markup with a picture drawn by Core Graphics: the
/// markup that the Rust renderer writes, which SVGView draws wrongly, and that of the
/// engine, which must match.
final class SVGDisplayTests: XCTestCase {
    private struct Case {
        let name: String
        /// In the form that the Rust renderer writes.
        let old: String
        let new: SVGMarkup
        /// The parts of the picture that hold one piece of text each. SwiftUI moves
        /// each text by less than a pixel or by one, so they are compared one by one.
        var textAreas: [CGRect] = []
        let expected: (ReferenceDrawing) -> Void
    }

    private static let picture = CGRect(x: 0, y: 0, width: 160, height: 120)
    private let black = ReferenceDrawing.color(0)
    private let writer = SVGTextWriter(theme: .mermaidDefault, config: LayoutConfig())

    // MARK: - Text

    func testLinesOfALabel() async throws {
        let label = TextBlock(lines: ["Order", "---", "placed"], width: 0, height: 0)
        try await assertDisplayed(Case(
            name: "label",
            old: """
                <text x="80" y="40" text-anchor="middle" font-family="Arial" font-size="24" fill="#000">\
                <tspan x="80" dy="0">Order</tspan><tspan x="80" dy="36"></tspan>\
                <tspan x="80" dy="36">placed</tspan></text>
                """,
            new: writer.block(label, at: LayoutPoint(x: 80, y: 40), size: 24, color: "#000", onBaseline: true),
            textAreas: [CGRect(x: 0, y: 0, width: 160, height: 60), CGRect(x: 0, y: 60, width: 160, height: 60)]
        ) {
            $0.text("Order", x: 80, y: 40, font: "Arial", size: 24, alignment: 0.5)
            $0.text("placed", x: 80, y: 112, font: "Arial", size: 24, alignment: 0.5)
        })
    }

    func testTextCentredOnALine() async throws {
        let halfLetter = CTFontGetXHeight(CTFontCreateWithName("Arial" as CFString, 40, nil)) / 2
        try await assertDisplayed(Case(
            name: "middle baseline",
            old: #"<text x="20" y="60" dominant-baseline="middle" font-family="Arial" font-size="40">xo</text>"#,
            new: writer.line(
                "xo", at: LayoutPoint(x: 20, y: 60), anchor: .start, size: 40, color: "#000", baseline: .middle
            ),
            textAreas: [Self.picture]
        ) { $0.text("xo", x: 20, y: 60 + halfLetter, font: "Arial", size: 40) })
    }

    func testTextAtTheEndWithReservedCharacters() async throws {
        try await assertDisplayed(Case(
            name: "end",
            old: """
                <text x="150" y="70" text-anchor="end" font-size="24" fill="#000" \
                font-family="Arial"><tspan>a &lt;b&gt; &amp; c</tspan></text>
                """,
            new: writer.line("a <b> & c", at: LayoutPoint(x: 150, y: 70), anchor: .end, size: 24, color: "#000"),
            textAreas: [Self.picture]
        ) { $0.text("a <b> & c", x: 150, y: 70, font: "Arial", size: 24, alignment: 1) })
    }

    func testTurnedText() async throws {
        let center = LayoutPoint(x: 60, y: 60)
        let label = writer.line("Units", at: center, anchor: .middle, size: 24, color: "#000")
        try await assertDisplayed(Case(
            name: "axis label",
            old: """
                <text x="60" y="60" text-anchor="middle" font-family="Arial" font-size="24" \
                transform="rotate(-90, 60, 60)">Units</text>
                """,
            new: SVGElements.rotated(by: -90, around: center, label),
            textAreas: [Self.picture]
        ) {
            $0.context.translateBy(x: 60, y: 60)
            $0.context.rotate(by: -.pi / 2)
            $0.text("Units", x: 0, y: 0, font: "Arial", size: 24, alignment: 0.5)
        })
    }

    func testFont() async throws {
        try await assertDisplayed(Case(
            name: "list of families",
            old: """
                <text x="20" y="70" font-size="32" \
                font-family="'trebuchet ms', verdana, arial, sans-serif">Total</text>
                """,
            new: writer.line("Total", at: LayoutPoint(x: 20, y: 70), anchor: .start, size: 32, color: "#000"),
            textAreas: [Self.picture]
        ) { $0.text("Total", x: 20, y: 70, font: "Arial", size: 32) })
    }

    func testBoldFont() async throws {
        let position = LayoutPoint(x: 20, y: 70)
        try await assertDisplayed(Case(
            name: "bold",
            old: #"<text x="20" y="70" font-size="32" font-family="Arial" font-weight="bold">Total</text>"#,
            new: writer.line("Total", at: position, anchor: .start, size: 32, color: "#000", weight: .bold),
            textAreas: [Self.picture]
        ) { $0.text("Total", x: 20, y: 70, font: "Arial-BoldMT", size: 32) })
    }

    func testLineOfTwoWeights() async throws {
        func width(_ run: SVGTextWriter.Run) -> Float {
            let name = run.weight == nil ? "Arial" : "Arial-BoldMT"
            return Float(ReferenceDrawing.width(of: run.text, font: name, size: 24))
        }
        let runs = [SVGTextWriter.Run(text: "one "), SVGTextWriter.Run(text: "two", weight: .bold)]
        let split = CGFloat(20 + width(runs[0]))
        let border = split.rounded() - 3
        let start = LayoutPoint(x: 20, y: 70)
        try await assertDisplayed(Case(
            name: "two weights",
            old: """
                <text x="20" y="70" font-family="Arial" font-size="24">one \
                <tspan font-weight="bold">two</tspan></text>
                """,
            new: writer.line(runs, at: start, anchor: .start, size: 24, color: "#000", width: width),
            textAreas: [
                CGRect(x: 0, y: 0, width: border, height: 120),
                CGRect(x: border, y: 0, width: 160 - border, height: 120),
            ]
        ) {
            $0.text("one", x: 20, y: 70, font: "Arial", size: 24)
            $0.text("two", x: split, y: 70, font: "Arial-BoldMT", size: 24)
        })
    }

    // MARK: - Colours

    func testColours() async throws {
        let box = LayoutRect(x: 20, y: 20, width: 120, height: 80)
        let area = CGRect(x: 20, y: 20, width: 120, height: 80)
        let colors: [(css: String, hex: Int, opacity: CGFloat)] = [
            ("hsl(240, 100%, 46.2745098039%)", 0x0000ec, 1), ("hsl(120deg 100% 50% / 0.5)", 0x00ff00, 0.5),
            ("hsla(30, 100%, 50%, 0.4)", 0xff8000, 0.4), ("rgba(248,25,252, 0.92)", 0xf819fc, 0.92),
            ("rgb(10 200 30)", 0x0ac81e, 1), ("rgb(1 2 3 / 50%)", 0x010203, 0.5),
            ("#ff000080", 0xff0000, 128 / 255), ("#0a08", 0x00aa00, 136 / 255),
        ]
        for color in colors {
            let ink = ReferenceDrawing.color(color.hex, opacity: color.opacity)
            try await assertDisplayed(Case(
                name: "fill \(color.css)",
                old: #"<rect x="20" y="20" width="120" height="80" fill="\#(color.css)"/>"#,
                new: "<rect \(rect: box) \(fill: color.css)/>"
            ) { $0.fill(area, ink) })
            try await assertDisplayed(Case(
                name: "stroke \(color.css)",
                old: #"<path d="M20 60 H140" stroke-width="30" stroke="\#(color.css)"/>"#,
                new: "<path d=\"M20 60 H140\" stroke-width=\"30\" \(stroke: color.css)/>"
            ) { $0.line([CGPoint(x: 20, y: 60), CGPoint(x: 140, y: 60)], width: 30, ink) })
        }
    }

    /// These forms are written unchanged or under another name, so SVGView has to know
    /// every one of them.
    func testNamedAndShortColours() async throws {
        let rows = try RenderGoldens.rows(of: "css-colors.txt")
        XCTAssertEqual(rows.count, 148)
        XCTAssertEqual(Set(rows.map { $0[0] }), CSSColorNames.all)
        var colors = try rows.map { (css: $0[0], hex: try XCTUnwrap(Int($0[1], radix: 16))) }
        colors += [("#1a2", 0x11aa22), ("#C0FFEE", 0xc0ffee)]

        var markup = SVGMarkup()
        for (index, color) in colors.enumerated() {
            let rect = LayoutRect(x: Float(index % 15 * 10), y: Float(index / 15 * 10), width: 10, height: 10)
            markup.append("<rect \(rect: rect) \(fill: color.css)/>")
        }
        let image = try await images(of: [markup.finished()])[0]
        let bitmap = try XCTUnwrap(PerceptualComparison.decode(image))
        for (index, color) in colors.enumerated() {
            let center = ((index / 15 * 10 + 5) * bitmap.width + index % 15 * 10 + 5) * 4
            let pixel = bitmap.rgba[center..<center + 3].reduce(0) { $0 << 8 | Int($1) }
            XCTAssertEqual(pixel, color.hex, color.css)
        }
    }

    // MARK: - Elements

    func testLinkedNode() async throws {
        let link = NodeLink(url: "https://example.com", title: "t", target: "_blank")
        try await assertDisplayed(Case(
            name: "link",
            old: """
                <a href="https://example.com" xlink:href="https://example.com"><title>t</title>\
                <rect x="20" y="20" width="120" height="80"/></a>
                """,
            new: SVGElements.linked(link, "<rect x=\"20\" y=\"20\" width=\"120\" height=\"80\"/>")
        ) { [black] in $0.fill(CGRect(x: 20, y: 20, width: 120, height: 80), black) })
    }

    func testDashPattern() async throws {
        try await assertDisplayed(Case(
            name: "pattern in a style",
            old: ##"<path d="M20 60 H140" stroke="#000" stroke-width="10" style="stroke-dasharray: 20 10"/>"##,
            new: "<path d=\"M20 60 H140\" stroke=\"#000\" stroke-width=\"10\"\(dashPattern: "20px 10")/>"
        ) { [black] in
            $0.line([CGPoint(x: 20, y: 60), CGPoint(x: 140, y: 60)], width: 10, black, dashes: [20, 10])
        })
    }

    // MARK: - Arrowheads

    /// Every marker at both ends of edges in several directions, four times enlarged.
    ///
    /// The expected picture is drawn from the `<marker>` elements that were recorded
    /// from the Rust renderer, by the rules of the SVG specification.
    func testArrowheads() async throws {
        let recorded = try RecordedMarker.all()
        let routes: [[LayoutPoint]] = [
            [LayoutPoint(x: 8, y: 15), LayoutPoint(x: 31, y: 15)],
            [LayoutPoint(x: 30, y: 4), LayoutPoint(x: 22, y: 24), LayoutPoint(x: 9, y: 12)],
            // The last two points coincide, and give the edge no direction.
            [LayoutPoint(x: 20, y: 24), LayoutPoint(x: 20, y: 6), LayoutPoint(x: 20, y: 6)],
        ]
        XCTAssertEqual(Set(RecordedMarker.names.values), Set(SVGMarkerShape.allCases))
        for (name, shape) in RecordedMarker.names {
            let marker = try XCTUnwrap(recorded[name], name)
            for (index, route) in routes.enumerated() {
                for atStart in [true, false] {
                    try await assertArrowhead(
                        shape, marker, on: route, atStart: atStart, "\(name), route \(index), start \(atStart)"
                    )
                }
            }
        }
    }

    func testEdgeWithoutPointsHasNoArrowhead() {
        XCTAssertTrue(SVGMarkers.marker(.arrowEnd, on: [], atStart: false, color: "red").isEmpty)
    }

    private func assertArrowhead(
        _ shape: SVGMarkerShape, _ marker: RecordedMarker, on route: [LayoutPoint], atStart: Bool, _ name: String
    ) async throws {
        let path: SVGMarkup = """
            <path d="\(SVGPathData.polyline(route))" fill="none" stroke="#64748B" stroke-width="0.5"
            """
        let old = try marker.markup + path.finished() + " marker-\(atStart ? "start" : "end")=\"url(#\(marker.id))\"/>"
        var new = path
        new.append("/>")
        new.append(SVGMarkers.marker(shape, on: route, atStart: atStart, color: "#64748B"))

        let expected = try ReferenceDrawing.png(width: 40, height: 30, scale: 4) { drawing in
            let points = route.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) }
            drawing.line(points, width: 0.5, RecordedMarker.color)
            marker.draw(on: drawing, at: points, atStart: atStart)
        }
        let drawn = try await images(of: [old, new.finished()], viewBox: "0 0 40 30")
        assert(drawn, match: expected, name)
    }

    // MARK: - Helpers

    private func images(of markups: [String], viewBox: String = "0 0 160 120") async throws -> [Data] {
        try await SVGRasterizer.pngs(of: markups.map { markup in
            let svg = """
                <svg xmlns="http://www.w3.org/2000/svg" viewBox="\(viewBox)" \
                xmlns:xlink="http://www.w3.org/1999/xlink">\
                <rect x="0" y="0" width="160" height="120" fill="#ffffff"/>\(markup)</svg>
                """
            return SVGRasterizer.Request(svg: svg, width: 160, height: 120)
        })
    }

    private func assertDisplayed(_ item: Case, line: UInt = #line) async throws {
        let drawn = try await images(of: [item.old, item.new.finished()])
        guard !item.textAreas.isEmpty else {
            return assert(drawn, match: try ReferenceDrawing.png(item.expected), item.name, line: line)
        }
        let matches = try drawn.map { image in
            try item.textAreas.map { try textMatches(in: $0, of: image, item.expected) }
        }
        XCTAssertTrue(matches[0].contains(false), "\(item.name): the old markup is drawn correctly", line: line)
        XCTAssertFalse(matches[1].contains(false), "\(item.name): \(matches[1])", line: line)
    }

    /// Check that the first image differs from the expected one and the second does not.
    private func assert(_ drawn: [Data], match expected: Data, _ name: String, line: UInt = #line) {
        XCTAssertNotNil(
            TiledComparison.mismatch(candidate: drawn[0], reference: expected),
            "\(name): the old markup is drawn correctly", line: line
        )
        let mismatch = TiledComparison.mismatch(candidate: drawn[1], reference: expected)
        XCTAssertNil(mismatch, name, line: line)
    }

    /// Whether a part of an image is the expected one, with the text at its place or
    /// on one of the whole pixels around it.
    private func textMatches(
        in area: CGRect, of image: Data, _ expected: (ReferenceDrawing) -> Void
    ) throws -> Bool {
        func part(of png: Data) throws -> Data {
            try XCTUnwrap(TiledComparison.png(of: XCTUnwrap(TiledComparison.image(png)), in: area))
        }
        let actual = try part(of: image)
        for offset in ReferenceDrawing.TextOffset.all {
            let reference = try part(of: ReferenceDrawing.png(textOffset: offset, expected))
            if TiledComparison.mismatch(candidate: actual, reference: reference) == nil { return true }
        }
        return false
    }
}
