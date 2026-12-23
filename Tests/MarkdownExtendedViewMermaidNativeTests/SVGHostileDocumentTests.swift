// SVGHostileDocumentTests.swift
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
import SVGView
import XCTest

import class SVGView.XMLElement

@testable import MarkdownExtendedViewMermaidNative

/// Documents that stopped SVGView, kept it busy or got past an earlier cleaning. A
/// failure of the drawing tests therefore ends the test run or hangs it.
final class SVGHostileDocumentTests: XCTestCase {
    private func document(_ content: String, _ attributes: String = "") -> String {
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 90 90\"\(attributes)>\(content)</svg>"
    }

    /// Clean, read and draw a document as the app does.
    @discardableResult
    private func draw(_ svg: String) async throws -> Data {
        try await SVGRasterizer.png(of: .init(svg: svg, width: 90, height: 90))
    }

    private func attributes(_ element: String) throws -> [String: String] {
        let tree = try XCTUnwrap(SVGSanitizer.tree(of: document(element)), element)
        return try XCTUnwrap(tree.contents.first as? XMLElement, element).attributes
    }

    // MARK: - Labels

    func testLabelsThatLookLikeMarkupStayAsWritten() {
        for label in [
            "is online=true", "x once = 5 y", "style=url(url(url(", "href=http://e.example", "@import a;",
            "fill:rgb", "&lt;script&gt;x&lt;/script&gt;",
        ] {
            let svg = document("<text>\(label)</text><rect width=\"9\"/><text aria-label=\"\(label)\">b</text>")
            XCTAssertEqual(SVGSanitizer.sanitize(svg), svg)
        }
    }

    #if canImport(Cmmdr)
    /// The Rust renderer writes labels and links of the author into the document.
    func testDiagramsWithLabelsThatLookLikeMarkupAreShownWhole() async throws {
        let link = String(repeating: "&", count: 210_000)
        for (code, label) in [
            ("flowchart LR\n A[is online=true] --> B[last]", "is online=true"),
            ("flowchart LR\n A[first] -->|x once=1| B[last]", "x once=1"),
            ("sequenceDiagram\n a->>b: retry only=3\n b->>a: last", "retry only=3"),
            ("flowchart LR\n A[a\u{1}b] --> B[last]", "ab"),
            ("flowchart LR\n A --> B[last]\n click A \"http://e.x\" \"t\" \"_\(link)\"\n style B fill:rgb", "last"),
        ] {
            guard case let .success(.svg(svg), _) = MermaidNativeRenderer.render(code: code, format: .vectorSVG) else {
                XCTFail("no document for \(code.prefix(60))")
                continue
            }
            var texts: [String] = []
            func collect(_ element: XMLElement) {
                texts.append(element.contents.compactMap { ($0 as? XMLText)?.text }.joined())
                element.contents.compactMap { $0 as? XMLElement }.forEach(collect)
            }
            collect(try XCTUnwrap(SVGSanitizer.tree(of: svg)))
            for expected in [label, "last"] {
                XCTAssertTrue(texts.contains { $0.contains(expected) }, "\(code.prefix(60)): \(texts)")
            }
            try await draw(svg)
        }
    }
    #endif

    func testForbiddenCharactersDoNotEndTheDocument() throws {
        for character in ["\u{0}", "\u{1}", "\u{B}", "\u{1F}", "\u{FFFE}", "\u{FFFF}"] {
            let svg = document("<text>a\(character)b</text><rect/>")
            XCTAssertTrue(SVGSanitizer.sanitize(svg).hasSuffix("><text>ab</text><rect/></svg>"))

            let markup: SVGMarkup = "<text>\(text: "a\(character)b")</text>"
            XCTAssertEqual(try markup.finished(), "<text>ab</text>")
        }
        let kept = document("<text>a\t\n\u{7F}\u{85}\u{FFFD}\u{1F469}\u{200D}\u{1F467}</text>")
        XCTAssertEqual(SVGSanitizer.sanitize(kept), kept)
    }

    // MARK: - Colours in other spellings

    func testUnsafeColorsAreFoundInEverySpelling() throws {
        for element in [
            "<rect id=\"a fill=\" fill=\"rgb\"/>", "<rect style=\"f ill:rgb\"/>",
            "<rect style=\"fi&#108;l:rgb\"/>", "<rect style=\"fill&#58;rgb\"/>",
            "<rect style=\"fill:rgb;\u{301}x\"/>", "<rect style=\"x:1;fill :\n r g b\"/>",
        ] {
            let attributes = try attributes(element)
            let written = [attributes["fill"], attributes["style"]].compactMap { $0 }.joined()
            XCTAssertTrue(written.contains(SVGPaintGuard.replacement), "\(element): \(attributes)")
        }
        XCTAssertEqual(try attributes("<rect style=\"f\\69ll:url(//e)\"/>")["style"], "")
    }

    func testDocumentWithItsOwnEntitiesIsRefused() {
        let svg = "<!DOCTYPE svg [<!ENTITY c \"rgb\">]>" + document("<rect fill=\"&c;\"/>")
        XCTAssertNil(SVGSanitizer.tree(of: svg))
        XCTAssertEqual(SVGSanitizer.sanitize(svg), "")
        XCTAssertNil(SVGSanitizer.tree(of: ""))
        XCTAssertNil(SVGSanitizer.tree(of: "<html><svg/></html>"))
    }

    func testReferencesOutOfTheDocumentAreRemovedWhereverTheyStand() throws {
        XCTAssertEqual(
            try attributes("<rect fill=\"url(http://e)\" filter=\"URL( '//e' )\" mask=\"url(#m)\" x:href=\"http://e\"/>"),
            ["fill": "none", "filter": "none", "mask": "url(#m)"]
        )
        XCTAssertEqual(try attributes("<rect style=\"fill:url(http://e\"/>")["style"], "fill:none")
        let sheet = SVGSanitizer.sanitize(document("<style>@import url(\"http://e;x\");.a{b:url(//e)}</style>"))
        XCTAssertFalse(sheet.contains("//e)") || sheet.contains("http://e"), sheet)
    }

    // MARK: - Values that stop SVGView or never end

    func testValuesThatSVGViewCannotReadAreRemoved() throws {
        for (name, value) in [
            ("stop-opacity", "nan"), ("fill-opacity", "inf"), ("opacity", "1e99"), ("width", "1e999"),
            ("preserveAspectRatio", " xMid"), ("preserveAspectRatio", "x y"), ("viewBox", "0 0 0 9"),
            ("viewBox", "0 0 nan 9"), ("d", "L1 1"), ("stroke-dasharray", "0.00001"),
            ("stroke-dasharray", "5 -5"), ("transform", "translate(1"), ("transform", "rotate(nan)"),
            ("transform", String(repeating: "scale(1)", count: 20_000)),
        ] {
            XCTAssertEqual(try attributes("<rect \(name)=\"\(value)\"/>"), [:], "\(name)=\(value)")
        }
    }

    func testOrdinaryValuesStayAsWritten() {
        let svg = document("""
            <g transform="translate(1.50, -2) rotate(-90 3.0 4)" opacity="0.5"><polygon points="1,2 3,4 5,6"/>\
            <path d=" M1 2L3 4Z" stroke-dasharray="5,3" stroke-width="1.5px"/><rect x="5%" width="1e2"/>\
            <svg preserveAspectRatio="xMidYMid meet" viewBox="0,0,9,9"/></g><use xlink:href="#a"/>
            """, " preserveAspectRatio=\"none\" xmlns:xlink=\"http://www.w3.org/1999/xlink\"")
        XCTAssertEqual(SVGSanitizer.sanitize(svg), svg)
    }

    func testListsAreCutAtTheFirstUnreadableNumber() throws {
        XCTAssertEqual(try attributes("<polygon points=\"1,2 3,4 a b\"/>")["points"], "1.0 2.0 3.0 4.0")
        XCTAssertEqual(try attributes("<polygon points=\"a b\"/>")["points"], "")
        XCTAssertEqual(
            try attributes("<g transform=\" translate( +.5 1e+2 ),scale(2)\"/>")["transform"],
            "translate(0.5, 100) scale(2)"
        )
    }

    /// A long label in a circle makes one of this size, with the dashes of the author.
    func testDashesTooSmallToBeSeenAreDrawnAsALine() async throws {
        func document(radius: Int, dash: String) -> String {
            let size = 2 * radius
            return """
                <svg viewBox="0 0 \(size) \(size)"><circle cx="\(radius)" cy="\(radius)" r="\(radius)" \
                stroke="red" stroke-dasharray="\(dash)"/><path style="stroke-dasharray:\(dash)"/></svg>
                """
        }
        let start = Date()
        try await draw(document(radius: 138_466, dash: "1"))
        XCTAssertLessThan(Date().timeIntervalSince(start), 5)
        XCTAssertFalse(SVGSanitizer.sanitize(document(radius: 138_466, dash: "1")).contains("dasharray"))

        let ordinary = document(radius: 1000, dash: "3,3")
        XCTAssertEqual(SVGSanitizer.sanitize(ordinary), ordinary)
    }

    func testDrawingValuesThatStoppedOrHungSVGView() async throws {
        let digits = String(repeating: "1", count: 60)
        for content in [
            "<linearGradient id=\"g\"><stop stop-opacity=\"nan\"/><stop offset=\"1\"/></linearGradient><rect fill=\"url(#g)\"/>",
            "<polygon points=\"a b\"/>", "<path d=\"L1 1\"/>", "<path d=\"M0 0L1e999 1A1 1 0 0 1 nan\"/>",
            "<g transform=\"translate(\(digits) x)\"><rect/></g>",
            "<g transform=\"\(String(repeating: "scale(1)", count: 20_000))\"><rect/></g>",
            "<line x2=\"1000000000\" stroke=\"red\" stroke-dasharray=\"0.1\"/>",
            "<line x2=\"90\" stroke=\"red\" stroke-dasharray=\"0,0\"/>",
            "<rect clip-path=\"url(#c)\"/><g id=\"c\" clip-path=\"url(#c)\"><rect/></g>",
        ] {
            try await draw(document(content))
        }
        try await draw(document("<rect/>", " preserveAspectRatio=\" xMid\""))
    }

    // MARK: - Structure

    func testDeeplyNestedElementsAreDroppedAndTheRestIsDrawn() async throws {
        let depth = 20_000
        let nested = String(repeating: "<g>", count: depth) + "<rect/>" + String(repeating: "</g>", count: depth)
        let tree = try XCTUnwrap(SVGSanitizer.tree(of: document(nested + "<circle r=\"9\"/>")))
        XCTAssertEqual((tree.contents.last as? XMLElement)?.name, "circle")
        try await draw(document(nested))
    }

    func testReferencesThatMultiplyAreRemoved() async throws {
        var levels = "<g id=\"l0\"><rect width=\"9\" height=\"9\"/></g>"
        for level in 1...8 {
            let uses = String(repeating: "<use xlink:href=\"#l\(level - 1)\"/>", count: 10)
            levels += "<g id=\"l\(level)\">\(uses)</g>"
        }
        let namespace = " xmlns:xlink=\"http://www.w3.org/1999/xlink\""
        XCTAssertFalse(SVGSanitizer.sanitize(document(levels, namespace)).contains("href=\"#"))
        try await draw(document(levels, namespace))
    }

    func testOrdinaryReferencesStay() {
        let svg = document("""
            <defs><g id="a"><rect/></g><rect id="c"/></defs><use xlink:href="#a" x="1"/>\
            <use xlink:href="#a" clip-path="url(#c)"/><use xlink:href="#missing"/>
            """, " xmlns:xlink=\"http://www.w3.org/1999/xlink\"")
        XCTAssertEqual(SVGSanitizer.sanitize(svg), svg)
    }

    // MARK: - Size

    func testLongValuesAreCleanedCompletelyAndInLinearTime() throws {
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        let link = String(repeating: "a", count: 1_100_000)
        let long = document("<a href=\"#\(link)\"><rect/></a><rect fill=\"rgb\"/>")
        XCTAssertFalse(SVGSanitizer.sanitize(long).contains("\"rgb\""))

        let urls = String(repeating: "url(", count: 20_000)
        let svg = document("<rect style=\"\(urls)\"/><text>style=\(urls)</text><rect style=\"fill:\(urls)\"/>")
        XCTAssertTrue(SVGSanitizer.sanitize(svg).contains("fill:none"))

        let points = String(repeating: "1,2 ", count: 20_000)
        XCTAssertEqual(try attributes("<polygon points=\"\(points)\"/>")["points"]?.count, points.count)
        XCTAssertLessThan(Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1e9, 20)
    }

    // MARK: - Holding documents

    func testLoadedDocumentIsHeldUnderItsKey() async {
        let cache = SVGDisplayCache()
        let key = MermaidCacheKey(source: "a", options: nil, format: .vectorSVG)
        let loaded = await cache.load(document("<rect/>"), for: key)
        XCTAssertEqual(loaded?.aspectRatio, 1)
        XCTAssertTrue(cache.document(for: key)?.node === loaded?.node)

        let other = MermaidCacheKey(source: "b", options: nil, format: .vectorSVG)
        let refused = await cache.load("not a document", for: other)
        XCTAssertNil(refused)
        XCTAssertNil(cache.document(for: other))
    }
}
