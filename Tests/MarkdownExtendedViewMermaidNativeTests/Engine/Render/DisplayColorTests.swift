// DisplayColorTests.swift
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

final class DisplayColorTests: XCTestCase {
    func testDrawableColoursStayAsWritten() {
        for color in ["#abc", "#A1B2C3", "none", "teal", "Black", "rebeccapurple"] {
            assertReads(color, color, 1)
        }
        assertReads("  #abc\n", "#abc", 1)
        assertReads("transparent", "none", 1)
        assertReads("Grey", "gray", 1)
        assertReads("magenta", "fuchsia", 1)
    }

    func testHexadecimalOpacity() {
        assertReads("#ff000080", "#ff0000", 128.0 / 255)
        assertReads("#F0a8", "#F0a", 136.0 / 255)
        assertReads("#12345600", "#123456", 0)
    }

    func testRGB() {
        for text in ["rgb(255, 170, 0)", "rgb(255 170 0)", "RGB( 100% , 66.667%, 0% )", "rgb(300, 170, -5)"] {
            assertReads(text, "#ffaa00", 1)
        }
        assertReads("rgb(0, 0, 160.5)", "#0000a1", 1)
        assertReads("rgba(248,250,252, 0.92)", "#f8fafc", 0.92)
        assertReads("rgb(1 2 3 / 25%)", "#010203", 0.25)
        assertReads("rgb(1, 2, 3, 7)", "#010203", 1)
    }

    func testHSL() {
        assertReads("hsl(240, 100%, 46.2745098039%)", "#0000ec", 1)
        assertReads("hsl(120deg 100% 50% / 0.5)", "#00ff00", 0.5)
        assertReads("hsla(-240, 100%, 50%, 0.25)", "#00ff00", 0.25)
        assertReads("hsl(0.25turn 100% 25%)", "#408000", 1)
        assertReads("hsl(200grad 100% 50%)", "#00ffff", 1)
        assertReads("hsl(3.14159265rad 100% 50%)", "#00ffff", 1)
        assertReads("hsl(none 0% 60%)", "#999999", 1)
    }

    func testUnrecognizedTextIsAVisibleGrey() {
        for text in [
            "", "url", "rgb", "rgb(", "rgb()", "rgb(1,2)", "rgb(1,2,3,4,5)", "rgb(a,b,c)", "rgb(inf,0,0)",
            "rgb(1 2 3 / 1 / 1)", "hsl(1 2 3", "hsl(3e38turn 100% 50%)", "#",
            "#12", "#12345", "#ggg", "#+f+f+f", "color(srgb 1 0 0)",
            "var(--main)", "url(#paint)", "currentColor", "クラス", "red\" onload=\"x", "red;}*{display:none",
        ] {
            XCTAssertEqual(DisplayColor(text), .unrecognized, text)
        }
        XCTAssertEqual(DisplayColor.unrecognized.code, "#808080")
    }

    func testAttributes() throws {
        try assertMarkup("\(fill: "#abc")", ##"fill="#abc""##)
        try assertMarkup("\(fill: "#abc", opacity: 0.12)", ##"fill="#abc" fill-opacity="0.12""##)
        try assertMarkup("\(stroke: "rgba(0,0,0,0.5)", opacity: 0.5)", ##"stroke="#000000" stroke-opacity="0.25""##)
        try assertMarkup("\(fill: "transparent", opacity: 0.5)", ##"fill="none""##)
        XCTAssertThrowsError(try ("\(fill: "red", opacity: .nan)" as SVGMarkup).finished())
    }

    private func assertReads(_ text: String, _ code: String, _ opacity: Float, line: UInt = #line) {
        let color = DisplayColor(text)
        XCTAssertEqual(color.code, code, text, line: line)
        XCTAssertEqual(color.opacity, opacity, accuracy: 1e-6, text, line: line)
    }

    private func assertMarkup(_ markup: SVGMarkup, _ expected: String, line: UInt = #line) throws {
        XCTAssertEqual(try markup.finished(), expected, line: line)
    }
}
