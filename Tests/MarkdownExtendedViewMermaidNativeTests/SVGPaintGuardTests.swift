// SVGPaintGuardTests.swift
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
import class SVGView.XMLElement
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// Colours on which SVGView stops the app must not reach it. A failure of the
/// parsing tests here therefore ends the test run instead of being reported, so the
/// tests of the text come first.
final class SVGPaintGuardTests: XCTestCase {
    /// Each of these stops SVGView 1.0.6 when it is used as a fill.
    private let unsafe = [
        "rgb", "r gb", " rgb ", "&#114;gb", "&#x72;gb",
        "url", "url(", "url()", "url(#",
        "rgb(nan,0,0)", "rgb(inf,0,0)", "rgb(0,-inf,0)", "rgb(1e30,0,0)", "rgb(1e30%,0%,0%)",
        "#ffffffffffffffff", "ffffffffffffffff", "0xffffffffffffffff", "#8000000000000000",
    ]

    /// SVGView reads these, in part as black, and they stay as written.
    private let safe = [
        "none", "transparent", "red", "#fff", "#1f2020", "#7fffffffffffffff", "", "#",
        "rgb(", "rgb(1,2,3)", "rgb(10%, 20%, 30%)", "rgba(1,2,3,0.5)", "hsl(1,2%,3%)",
        "url(#a)", "url(#)", "currentColor", "inherit",
    ]

    private func document(_ content: String) -> String {
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 9 9\">\(content)</svg>"
    }

    /// Compare two documents by content. The order and the quotes of attributes may
    /// change when a document is cleaned, because the cleaned one is written anew.
    private func assertSameContent(
        _ svg: String, _ expected: String, _ message: String = "", line: UInt = #line
    ) {
        func lines(_ svg: String) -> [String] {
            guard let root = DOMParser.parse(string: svg) else { return [] }
            var lines: [String] = []
            func add(_ element: XMLElement, depth: Int) {
                let attributes = element.attributes.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
                lines.append("\(depth) \(element.name) \(attributes)")
                for content in element.contents {
                    if let child = content as? XMLElement { add(child, depth: depth + 1) }
                    if let text = content as? XMLText { lines.append("\(depth) text \(text.text)") }
                }
            }
            add(root, depth: 0)
            return lines
        }
        XCTAssertFalse(lines(expected).isEmpty, "unreadable: \(expected)", line: line)
        XCTAssertEqual(lines(svg), lines(expected), message, line: line)
    }

    // MARK: - Text

    func testUnsafeColorsAreReplacedInAttributes() {
        for color in unsafe {
            for name in ["fill", "stroke", "color", "stop-color"] {
                let out = SVGSanitizer.sanitize(document("<rect \(name)=\"\(color)\" width=\"9\"/>"))
                assertSameContent(out, document("<rect \(name)=\"#808080\" width=\"9\"/>"), "\(name) \(color)")
            }
        }
    }

    func testUnsafeColorsAreReplacedInStyles() {
        for color in unsafe {
            let inline = SVGSanitizer.sanitize(document("<rect style='x:1;fill: \(color);stroke:red'/>"))
            XCTAssertFalse(inline.contains(color) && color != "url", inline)
            XCTAssertTrue(inline.contains("fill:#808080") || inline.contains("fill: none"), inline)
            XCTAssertTrue(inline.contains("x:1;"), inline)
            XCTAssertTrue(inline.contains(";stroke:red"), inline)

            let sheet = SVGSanitizer.sanitize(document("<style>.a{fill: \(color)} .b{stroke:red}</style>"))
            XCTAssertTrue(sheet.contains("fill:#808080}") || sheet.contains("fill: none}"), sheet)
            XCTAssertTrue(sheet.contains(".b{stroke:red}"), sheet)
        }
    }

    func testSafeColorsStayAsWritten() {
        for color in safe {
            let svg = document("""
                <style>.a { fill: \(color); }</style>\
                <rect fill="\(color)" stroke='\(color)' style="stop-color: \(color); fill:red"/>
                """)
            XCTAssertEqual(SVGSanitizer.sanitize(svg), svg)
        }
    }

    func testColorThatRefersToItselfIsReplaced() {
        let svg = document("<rect fill=\"currentColor\" color=\"currentColor\" style=\"color: currentColor\"/>")
        assertSameContent(
            SVGSanitizer.sanitize(svg),
            document("<rect fill=\"currentColor\" color=\"#808080\" style=\"color:#808080\"/>")
        )
    }

    func testRemovedReferenceLeavesNoEmptyURL() {
        let out = SVGSanitizer.sanitize(document("""
            <style>.a{fill:url(https://e.example/a)}</style><rect style="fill: url('//e.example/b')"/>
            """))
        assertSameContent(out, document("<style>.a{fill:none}</style><rect style=\"fill: none\"/>"))
    }

    func testOnlyColorPropertiesOfTagsAreTouched() {
        let svg = document("""
            <g data-fill="rgb" id="rgb" title="a > b"><text>set fill="rgb" or fill:rgb</text></g>\
            <rect style="my-fill:rgb;fill-rule:rgb"/>
            """)
        XCTAssertEqual(SVGSanitizer.sanitize(svg), svg)
    }

    func testAttributeAfterABracketInAnotherIsReached() {
        let out = SVGSanitizer.sanitize(document("<rect aria-label=\"a > b\"\n fill = 'rgb'/>"))
        assertSameContent(out, document("<rect aria-label=\"a > b\"\n fill=\"#808080\"/>"))
    }

    // MARK: - SVGView

    func testSVGViewReadsEveryCleanedColor() {
        for color in unsafe + safe {
            let shapes = ["fill", "stroke", "color"].map { name in
                """
                <rect width="9" height="9" \(name)="\(color)"/>\
                <rect width="9" height="9" style="\(name): \(color)"/>\
                <rect width="9" height="9" fill="currentColor" stroke="currentColor" \(name)="\(color)"/>
                """
            }
            let svg = document("""
                <style>text{fill: \(color);color:currentColor}</style><text>a</text>\(shapes.joined())\
                <linearGradient id="g"><stop stop-color="\(color)"/></linearGradient>
                """)
            XCTAssertNotNil(SVGParser.parse(string: SVGSanitizer.sanitize(svg)), color)
        }
    }

    #if canImport(Cmmdr)
    /// The Rust renderer writes the colours of the author into the document unchanged.
    func testDiagramsWithUnsafeColorsCanBeShown() {
        for color in ["rgb", "url", "url()", "#ffffffffffffffff", "currentColor"] {
            let code = "flowchart TD\n A[Start] --> B\n style A fill:\(color),stroke:\(color),color:\(color)\n"
            guard case let .success(.svg(svg), _) = MermaidNativeRenderer.render(code: code, format: .vectorSVG) else {
                XCTFail("no document for \(color)")
                continue
            }
            XCTAssertNotNil(SVGParser.parse(string: SVGSanitizer.sanitize(svg)), color)
        }
    }
    #endif

    func testManyTagsAreCleanedInLinearTime() {
        let svg = document(String(repeating: "<rect fill=\"rgb\" x=\"é\"/>", count: 20_000))
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        let out = SVGSanitizer.sanitize(svg)
        XCTAssertLessThan(Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1e9, 10)
        XCTAssertFalse(out.contains("\"rgb\""))
    }
}
