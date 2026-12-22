// SVGTextWriterTests.swift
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

final class SVGTextWriterTests: XCTestCase {
    private let writer = RenderFixtures.writer
    private let label = RenderFixtures.label("First & <b>", "---", "Third")
    private let corner = LayoutPoint(x: 3, y: 4)

    func testBlocksMatchRust() throws {
        let position = LayoutPoint(x: 100.126, y: 50)
        try assertMatchesRust([
            "block default": writer.block(label, at: position),
            "block colour": writer.block(label, at: position, color: "#ff0000"),
            "block start": writer.block(RenderFixtures.label("x"), at: corner, anchor: .start),
            "block sized": writer.block(label, at: corner, anchor: .end, size: 11.9, color: "red", onBaseline: true),
            "block weight": writer.block(label, at: corner, anchor: .start, size: 11.9, weight: .semibold),
            "block bold": writer.block(label, at: corner, color: "red", weight: .bold, onBaseline: true),
            "block empty": writer.block(RenderFixtures.label(), at: LayoutPoint(x: 1, y: 2)),
        ])
    }

    func testLinesMatchRust() throws {
        let position = LayoutPoint(x: 1.005, y: 2.015)
        let numbered = [(1, "one"), (2, "two & 2"), (5, "five")]
            .map { SVGTextWriter.NumberedLine(index: $0.0, text: $0.1) }
        func lines(_ lines: [SVGTextWriter.NumberedLine], _ anchor: SVGTextAnchor, bold: Int?) -> SVGMarkup {
            writer.lines(
                lines, x: 10, firstBaseline: 20, lineHeight: 17.85,
                anchor: anchor, color: "#123", boldPosition: bold
            )
        }
        try assertMatchesRust([
            "line": writer.line("a<b", at: position, anchor: .middle, color: "#abc"),
            "line sized": writer.line("a'b", at: position, anchor: .end, size: 11.2, color: "#abc"),
            "lines plain": lines(numbered, .middle, bold: nil),
            "lines bold": lines(numbered, .start, bold: 1),
            "lines empty": lines([], .start, bold: nil),
        ])
    }

    func testNodeLabelsMatchRust() throws {
        let plain = RenderFixtures.node("One", "Two")
        let sections = RenderFixtures.node("<<interface>>", "Shape", " --- ", "+area() int", "", "---", "+draw()")
        var styled = sections
        styled.style.stroke = "teal"
        try assertMatchesRust([
            "node plain": writer.nodeLabel(plain),
            "node class": writer.nodeLabel(sections, color: "#f0f"),
            "node bare": writer.nodeLabel(RenderFixtures.node("---", "only member")),
            "dividers none": writer.dividers(of: plain, lineHeight: 17.85),
            "dividers class": writer.dividers(of: sections, lineHeight: 17.85),
            "dividers styled": writer.dividers(of: styled, lineHeight: 21),
        ])
    }

    func testFontFamiliesMatchRust() throws {
        let expected = try RenderGoldens.helpers()
        let families = [
            "", "  ", " , '' , \"\"", "'trebuchet ms', verdana, arial", "Inter, \"Segoe UI\"",
            "''\"Odd\"''", "\"'Odd'\"", "\u{00a0}Noto Sans\u{3000},クラス",
        ]
        for (index, family) in families.enumerated() {
            XCTAssertEqual(SVGTextWriter.normalizedFontFamily(family), expected["family \(index)"], family)
        }
    }

    /// Unlike the Rust renderer, which copies both into the attribute as they are.
    func testColourAndFontFamilyAreFiltered() throws {
        var theme = RenderFixtures.theme
        theme.fontFamily = "x\" onload=\"y"
        let writer = SVGTextWriter(theme: theme, config: RenderFixtures.config)
        let text = try writer.line("a", at: corner, anchor: .start, color: "red\" onclick=\"z").finished()
        XCTAssertTrue(text.contains("font-family=\"x onload=y\""), text)
        XCTAssertTrue(text.contains("fill=\"red onclick=z\""), text)
    }

    private func assertMatchesRust(_ cases: [String: SVGMarkup]) throws {
        let expected = try RenderGoldens.helpers()
        for (name, markup) in cases {
            XCTAssertEqual(try markup.finished(), try XCTUnwrap(expected[name], name), name)
        }
    }
}
