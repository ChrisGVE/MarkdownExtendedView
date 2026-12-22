// SVGViewSupportTests.swift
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

/// Which parts of SVG the view that displays diagrams draws, shown on images.
///
/// Every case draws a piece of markup and a plain equivalent, and compares the two
/// images. The first group are parts that work. The second group are parts that
/// SVGView 1.0.6 leaves out or draws wrongly; their tests pin what it draws instead,
/// so a version of SVGView that draws one of them correctly makes its test fail.
final class SVGViewSupportTests: XCTestCase {
    /// Markup, and simpler markup that a browser draws in the same way.
    private struct Case {
        let name: String
        let markup: String
        let equivalent: String
    }

    /// As `Case`, with markup for what SVGView draws in reality, where plain markup
    /// can show it.
    private struct Defect {
        let name: String
        let markup: String
        let equivalent: String
        var drawnInstead: String?
    }

    // MARK: - Parts that work

    /// The plain shapes that all other cases are compared with.
    func testBasicShapesFillTheRightPixels() async throws {
        let markup = """
            <rect x="10" y="10" width="40" height="30" fill="#ff0000"/>\
            <circle cx="90" cy="25" r="15" fill="#00ff00"/>\
            <polygon points="120,10 150,10 150,40 120,40" fill="#0000ff"/>\
            <path d="M 10 60 L 50 60 L 50 90 L 10 90 Z" fill="none" stroke="#000000" stroke-width="6"/>\
            <line x1="70" y1="75" x2="110" y2="75" stroke="#ff00ff" stroke-width="10"/>
            """
        let png = try await images(of: [markup])[0]
        let bitmap = try XCTUnwrap(PerceptualComparison.decode(png))
        func color(_ x: Int, _ y: Int) -> [UInt8] {
            Array(bitmap.rgba[((y * bitmap.width + x) * 4)..<((y * bitmap.width + x) * 4 + 3)])
        }
        let red: [UInt8] = [255, 0, 0], green: [UInt8] = [0, 255, 0], blue: [UInt8] = [0, 0, 255]
        let white: [UInt8] = [255, 255, 255], black: [UInt8] = [0, 0, 0], magenta: [UInt8] = [255, 0, 255]
        XCTAssertEqual([color(11, 11), color(48, 38), color(52, 20)], [red, red, white])
        XCTAssertEqual([color(90, 25), color(90, 12), color(77, 12)], [green, green, white])
        XCTAssertEqual([color(121, 11), color(148, 38), color(135, 42)], [blue, blue, white])
        XCTAssertEqual([color(30, 60), color(30, 75), color(10, 75)], [black, white, black])
        XCTAssertEqual([color(90, 71), color(90, 79), color(90, 85)], [magenta, magenta, white])
    }

    func testShapesAndPaths() async throws {
        try await assertDrawn([
            Case(name: "ellipse", markup: ##"<ellipse cx="80" cy="60" rx="30" ry="30"/>"##,
                 equivalent: ##"<circle cx="80" cy="60" r="30"/>"##),
            Case(name: "polyline",
                 markup: ##"<polyline points="20,20 80,100 140,20" fill="none" stroke="#000" stroke-width="4"/>"##,
                 equivalent: ##"<path d="M 20 20 L 80 100 L 140 20" fill="none" stroke="#000" stroke-width="4"/>"##),
            Case(name: "horizontal and vertical path commands", markup: ##"<path d="M20 20 H140 V100 H20 Z"/>"##,
                 equivalent: ##"<rect x="20" y="20" width="120" height="80"/>"##),
            Case(name: "relative path commands", markup: ##"<path d="m20 20 l120 0 v80 h-120 z"/>"##,
                 equivalent: ##"<rect x="20" y="20" width="120" height="80"/>"##),
            Case(name: "arcs", markup: ##"<path d="M 50 60 A 30 30 0 1 1 110 60 A 30 30 0 0 1 50 60 Z"/>"##,
                 equivalent: ##"<circle cx="80" cy="60" r="30"/>"##),
            // Large corners are less exact: SwiftUI bends them a little differently.
            Case(name: "small rounded corners",
                 markup: ##"<rect x="20" y="20" width="120" height="80" rx="6" ry="6"/>"##,
                 equivalent: ##"""
                 <path d="M26 20 H134 A6 6 0 0 1 140 26 V94 A6 6 0 0 1 134 100 H26 \##
                 A6 6 0 0 1 20 94 V26 A6 6 0 0 1 26 20 Z"/>
                 """##),
        ])
    }

    func testStrokes() async throws {
        let line = ##"<line x1="20" y1="60" x2="140" y2="60" stroke="#000" stroke-width="10""##
        try await assertDrawn([
            Case(name: "dash pattern", markup: line + ##" stroke-dasharray="20 30"/>"##,
                 equivalent: ##"<path d="M20 55h20v10h-20z M70 55h20v10h-20z M120 55h20v10h-20z"/>"##),
            Case(name: "dash pattern with commas", markup: line + ##" stroke-dasharray="20,30"/>"##,
                 equivalent: line + ##" stroke-dasharray="20 30"/>"##),
            Case(name: "dash pattern without gaps", markup: line + ##" stroke-dasharray="1,0"/>"##,
                 equivalent: line + "/>"),
            Case(name: "round ends", markup: line + ##" stroke-linecap="round"/>"##,
                 equivalent: ##"<rect x="15" y="55" width="130" height="10" rx="5" ry="5"/>"##),
            Case(name: "stroke opacity",
                 markup: ##"<rect x="20" y="20" width="99" height="80" fill="none" stroke="#000" stroke-width="20" stroke-opacity="0.4"/>"##,
                 equivalent: ##"<rect x="20" y="20" width="99" height="80" fill="none" stroke="#999" stroke-width="20"/>"##),
        ])
    }

    func testColoursAndOpacity() async throws {
        try await assertDrawn([
            Case(name: "short hexadecimal colour", markup: box("#fa0"), equivalent: box("#ffaa00")),
            Case(name: "named colour", markup: box("teal"), equivalent: box("#008080")),
            Case(name: "rgb()", markup: box("rgb(255, 170, 0)"), equivalent: box("#ffaa00")),
            Case(name: "no fill", markup: box("none"), equivalent: ""),
            Case(name: "fill opacity", markup: box("#000", ##"fill-opacity="0.4""##), equivalent: box("#999")),
            Case(name: "fill opacity beside a stroke",
                 markup: box("#000", ##"fill-opacity="0.4" stroke="#000" stroke-width="20""##),
                 equivalent: box("#999", ##"stroke="#000" stroke-width="20""##)),
            Case(name: "opacity", markup: box("#000", ##"opacity="0.4""##), equivalent: box("#999")),
            Case(name: "group opacity", markup: ##"<g opacity="0.4">"## + box("#000") + "</g>", equivalent: box("#999")),
            Case(name: "inherited fill", markup: ##"<g fill="#ffaa00"><rect x="20" y="20" width="120" height="80"/></g>"##,
                 equivalent: box("#ffaa00")),
        ])
    }

    func testStyles() async throws {
        let classed = ##"<rect class="a" x="20" y="20" width="120" height="80"/>"##
        try await assertDrawn([
            Case(name: "class rule", markup: "<style>.a{fill:#ffaa00;}</style>" + classed, equivalent: box("#ffaa00")),
            Case(name: "element rule", markup: "<style>rect{fill:#ffaa00;}</style>" + classed,
                 equivalent: box("#ffaa00")),
            Case(name: "rule on the root element",
                 markup: "<style>svg{fill:#ffaa00;}</style>" + classed, equivalent: box("#ffaa00")),
            Case(name: "style attribute", markup: box("#000", ##"style="fill: #ffaa00;""##), equivalent: box("#ffaa00")),
        ])
    }

    func testTransforms() async throws {
        let small = ##"<rect x="0" y="0" width="40" height="20"/>"##
        try await assertDrawn([
            Case(name: "translate", markup: ##"<g transform="translate(30 50)">\##(small)</g>"##,
                 equivalent: ##"<rect x="30" y="50" width="40" height="20"/>"##),
            Case(name: "translate then rotate", markup: ##"<g transform="translate(80,50) rotate(90)">\##(small)</g>"##,
                 equivalent: ##"<rect x="60" y="50" width="20" height="40"/>"##),
            Case(name: "rotate around a point", markup: ##"<g transform="rotate(90 40 40)">\##(small)</g>"##,
                 equivalent: ##"<rect x="60" y="0" width="20" height="40"/>"##),
            Case(name: "scale", markup: ##"<g transform="translate(10 10) scale(2.5)">\##(small)</g>"##,
                 equivalent: ##"<rect x="10" y="10" width="100" height="50"/>"##),
        ])
    }

    func testText() async throws {
        try await assertDrawn([
            Case(name: "text in a moved group", markup: ##"<g transform="translate(20 30)">\##(text("Fig", x: 10, y: 40))</g>"##,
                 equivalent: text("Fig", x: 30, y: 70)),
            Case(name: "size in pixels and anchor by style",
                 markup: ##"<text x="80" y="70" font-size="40px" style="text-anchor: middle;">Fig</text>"##,
                 equivalent: text("Fig", x: 80, y: 70, ##"text-anchor="middle""##)),
            Case(name: "escaped characters", markup: text("&#60;&amp;&#62;", x: 20, y: 70),
                 equivalent: text("&lt;&amp;&gt;", x: 20, y: 70)),
            Case(name: "text style by class",
                 markup: ##"<style>.t{fill:#ff0000;}</style><text class="t" x="20" y="70" font-size="40">Fig</text>"##,
                 equivalent: text("Fig", x: 20, y: 70, ##"fill="#ff0000""##)),
        ])
    }

    /// The ink of a text starts at, ends at or surrounds its position, and an upright
    /// letter stands on the baseline.
    func testTextStandsWhereItsAnchorSays() async throws {
        let anchors = ["start", "middle", "end"]
        let drawn = try await images(of: anchors.map { text("HHH", x: 80, y: 70, ##"text-anchor="\##($0)""##) })
        let ink = try drawn.map { try XCTUnwrap(inkBounds(of: $0)) }
        XCTAssertEqual(ink[0].minX, 80, accuracy: 5)
        XCTAssertEqual(ink[1].midX, 80, accuracy: 2)
        XCTAssertEqual(ink[2].maxX, 80, accuracy: 5)
        for bounds in ink { XCTAssertEqual(bounds.maxY, 70, accuracy: 1.5) }
    }

    /// The view box may start below zero, as in sequence diagrams and git graphs.
    func testViewBoxWithAnOffset() async throws {
        func svg(_ viewBox: String, _ x: Int, _ y: Int) -> String {
            """
            <svg xmlns="http://www.w3.org/2000/svg" width="100%" viewBox="\(viewBox)">\
            <rect x="\(x)" y="\(y)" width="60" height="40"/></svg>
            """
        }
        let drawn = try await SVGRasterizer.pngs(of: [svg("-50 -10.5 160 120", -30, 20), svg("0 -0.5 160 120", 20, 30)].map {
            SVGRasterizer.Request(svg: $0, width: 160, height: 120)
        })
        XCTAssertNil(TiledComparison.mismatch(candidate: drawn[0], reference: drawn[1]))
    }

    // MARK: - Parts that do not work

    func testDefectsOfText() async throws {
        let plain = text("Fig", x: 20, y: 70)
        try await assertDefects([
            Defect(name: "a label in a tspan is missing",
                   markup: ##"<text x="20" y="70" font-size="40"><tspan x="20" dy="0">Fig</tspan></text>"##,
                   equivalent: plain, drawnInstead: ""),
            Defect(name: "text after the first tspan is missing",
                   markup: ##"<text x="20" y="50" font-size="40">Fig<tspan x="20" dy="40">Top</tspan></text>"##,
                   equivalent: text("Fig", x: 20, y: 50) + text("Top", x: 20, y: 90),
                   drawnInstead: text("Fig", x: 20, y: 50)),
            Defect(name: "text with a rotation of its own stands in the wrong place",
                   markup: text("Fig", x: 60, y: 30, ##"transform="rotate(90 60 30)""##),
                   equivalent: ##"<g transform="translate(60 30) rotate(90)">\##(text("Fig", x: 0, y: 0))</g>"##),
            Defect(name: "vertical alignment is ignored",
                   markup: text("Fig", x: 20, y: 70, ##"dominant-baseline="hanging""##),
                   equivalent: text("Fig", x: 20, y: 100), drawnInstead: plain),
            Defect(name: "a shift of the line is ignored",
                   markup: text("Fig", x: 20, y: 50, ##"dy="20""##), equivalent: plain,
                   drawnInstead: text("Fig", x: 20, y: 50)),
        ])
    }

    func testDefectsOfElements() async throws {
        let line = ##"<path d="M20 60 H100" stroke="#000" stroke-width="4""##
        let marker = ##"""
            <defs><marker id="m" viewBox="0 0 10 10" refX="0" refY="5" markerUnits="userSpaceOnUse" \##
            markerWidth="40" markerHeight="40" orient="auto"><path d="M0 0 L10 5 L0 10z"/></marker></defs>
            """##
        try await assertDefects([
            Defect(name: "markers are missing",
                   markup: marker + line + ##" marker-end="url(#m)"/>"##,
                   equivalent: line + ##"/><path d="M100 40 L140 60 L100 80z"/>"##, drawnInstead: line + "/>"),
            Defect(name: "the content of a link is missing",
                   markup: ##"<a href="#x"><title>t</title>"## + box("#000") + "</a>",
                   equivalent: box("#000"), drawnInstead: ""),
        ])
    }

    func testDefectsOfColours() async throws {
        try await assertDefects([
            Defect(name: "hsl() is black", markup: box("hsl(120, 100%, 50%)"),
                   equivalent: box("#00ff00"), drawnInstead: box("#000")),
            Defect(name: "hsl() with an opacity is black", markup: box("hsl(120deg 100% 50% / 0.5)"),
                   equivalent: box("#80ff80"), drawnInstead: box("#000")),
            Defect(name: "rgba() is black", markup: box("rgba(255,170,0,0.5)"),
                   equivalent: box("#ffd580"), drawnInstead: box("#000")),
        ])
    }

    func testDefectsOfColourNames() async throws {
        try await assertDefects([
            Defect(name: "magenta is unknown", markup: box("magenta"), equivalent: box("#ff00ff")),
            Defect(name: "the spelling grey is unknown", markup: box("grey"), equivalent: box("gray")),
        ])
    }

    func testDefectsOfHexadecimalOpacity() async throws {
        try await assertDefects([
            Defect(name: "eight digits are read from the wrong end", markup: box("#ff000080"),
                   equivalent: box("#ff8080"), drawnInstead: box("#000080")),
            Defect(name: "four digits are read as a number", markup: box("#f008"),
                   equivalent: box("#ff7777"), drawnInstead: box("#00f008")),
        ])
    }

    func testDefectsOfStyles() async throws {
        let line = ##"<path d="M20 60 H140" stroke="#000" stroke-width="20""##
        try await assertDefects([
            Defect(name: "a rule does not replace an attribute",
                   markup: "<style>rect{fill:#ffaa00;}</style>" + box("#000"),
                   equivalent: box("#ffaa00"), drawnInstead: box("#000")),
            Defect(name: "a dash pattern in a style attribute loses its spaces",
                   markup: line + ##" style="stroke-dasharray: 10 5"/>"##,
                   equivalent: line + ##" stroke-dasharray="10 5"/>"##,
                   drawnInstead: line + ##" stroke-dasharray="105"/>"##),
        ])
    }

    /// The weight and a list of fonts have no plain equivalent, so these cases show
    /// that they change nothing or fall back.
    func testDefectsOfFonts() async throws {
        let normal = text("Fig", x: 20, y: 70, ##"font-family="Courier New""##)
        let drawn = try await images(of: [
            normal,
            text("Fig", x: 20, y: 70, ##"font-family="Courier New" font-weight="bold""##),
            text("Fig", x: 20, y: 70, ##"font-family="Courier New, monospace""##),
            text("Fig", x: 20, y: 70, ##"font-family="No Such Font""##),
        ])
        XCTAssertNil(TiledComparison.mismatch(candidate: drawn[1], reference: drawn[0]), "bold has an effect")
        XCTAssertNotNil(TiledComparison.mismatch(candidate: drawn[2], reference: drawn[0]), "font lists work")
        XCTAssertNil(TiledComparison.mismatch(candidate: drawn[2], reference: drawn[3]), "font lists work")
    }

    // MARK: - Helpers

    private func box(_ fill: String, _ attributes: String = "") -> String {
        ##"<rect x="20" y="20" width="120" height="80" fill="\##(fill)" \##(attributes)/>"##
    }

    private func text(_ text: String, x: Int, y: Int, _ attributes: String = "") -> String {
        ##"<text x="\##(x)" y="\##(y)" font-size="40" \##(attributes)>\##(text)</text>"##
    }

    /// The smallest rectangle around all pixels that are not nearly white.
    private func inkBounds(of png: Data) -> CGRect? {
        guard let bitmap = PerceptualComparison.decode(png) else { return nil }
        var bounds = CGRect.null
        for y in 0..<bitmap.height {
            for x in 0..<bitmap.width where bitmap.rgba[(y * bitmap.width + x) * 4] < 128 {
                bounds = bounds.union(CGRect(x: x, y: y, width: 1, height: 1))
            }
        }
        return bounds.isNull ? nil : bounds
    }

    private func images(of markups: [String]) async throws -> [Data] {
        try await SVGRasterizer.pngs(of: markups.map { markup in
            let svg = """
                <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 120">\
                <rect x="0" y="0" width="160" height="120" fill="#ffffff"/>\(markup)</svg>
                """
            return SVGRasterizer.Request(svg: svg, width: 160, height: 120)
        })
    }

    private func assertDrawn(_ cases: [Case], line: UInt = #line) async throws {
        let drawn = try await images(of: cases.flatMap { [$0.markup, $0.equivalent] })
        for (index, item) in cases.enumerated() {
            let mismatch = TiledComparison.mismatch(candidate: drawn[index * 2], reference: drawn[index * 2 + 1])
            XCTAssertNil(mismatch, item.name, line: line)
        }
    }

    private func assertDefects(_ cases: [Defect], line: UInt = #line) async throws {
        let drawn = try await images(of: cases.flatMap { [$0.markup, $0.equivalent, $0.drawnInstead ?? ""] })
        for (index, item) in cases.enumerated() {
            let (actual, right, wrong) = (drawn[index * 3], drawn[index * 3 + 1], drawn[index * 3 + 2])
            XCTAssertNotNil(
                TiledComparison.mismatch(candidate: actual, reference: right), "now correct: \(item.name)", line: line
            )
            if item.drawnInstead != nil {
                XCTAssertNil(TiledComparison.mismatch(candidate: actual, reference: wrong), item.name, line: line)
            }
        }
    }
}
