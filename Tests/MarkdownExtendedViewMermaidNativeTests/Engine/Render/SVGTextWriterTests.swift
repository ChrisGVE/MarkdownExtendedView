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
        ])
        let dividers = [
            "dividers none": writer.dividers(of: plain, lineHeight: 17.85),
            "dividers class": writer.dividers(of: sections, lineHeight: 17.85),
            "dividers styled": writer.dividers(of: styled, lineHeight: 21),
        ]
        for (name, markup) in dividers {
            XCTAssertEqual(try markup.finished(), try RenderGoldens.helpers()[name], name)
        }
    }

    /// The fonts are part of the engine, whatever font the theme or its author names.
    func testNamesOneFontForEachWeight() throws {
        let regular = try writer.line("a", at: corner, anchor: .start, color: "red").finished()
        let bold = try writer.line("a", at: corner, anchor: .start, color: "red", weight: .semibold).finished()
        XCTAssertTrue(regular.contains(" font-family=\"Arial\" "), regular)
        XCTAssertFalse(regular.contains("font-weight"), regular)
        XCTAssertTrue(bold.contains(" font-family=\"Arial-BoldMT\" "), bold)
        XCTAssertTrue(bold.contains(" font-weight=\"600\""), bold)
    }

    func testEveryLineIsAnElementOfItsOwn() throws {
        let block = try writer.block(label, at: corner).finished()
        XCTAssertFalse(block.contains("tspan"))
        XCTAssertEqual(block.components(separatedBy: "<text ").count - 1, 2)
        XCTAssertEqual(try writer.line(" \u{3000}", at: corner, anchor: .start, color: "red").finished(), "")
    }

    func testMiddleBaselineIsFoldedIntoThePosition() throws {
        let line = writer.line(
            "a", at: LayoutPoint(x: 0, y: 50), anchor: .start, size: 20, color: "red", baseline: .middle
        )
        XCTAssertEqual(try PlacedText.lines(in: line.finished())[0].y, 55.19, accuracy: 0.001)
    }

    func testPartsOfALineFollowEachOther() throws {
        let runs = [
            SVGTextWriter.Run(text: "ab "), SVGTextWriter.Run(text: "cd", weight: .bold), SVGTextWriter.Run(text: " e"),
        ]
        func place(_ anchor: SVGTextAnchor) throws -> [PlacedText] {
            let markup = writer.line(runs, at: LayoutPoint(x: 100, y: 7), anchor: anchor, color: "red") { run in
                Float(run.text.count) * (run.weight == nil ? 10 : 20)
            }
            return try PlacedText.lines(in: markup.finished())
        }
        // The parts are 30, 40 and 20 wide, and the last one begins with a space.
        XCTAssertEqual(try place(.start).map(\.x), [100, 130, 180])
        XCTAssertEqual(try place(.middle).map(\.x), [55, 85, 135])
        XCTAssertEqual(try place(.end).map(\.x), [10, 40, 90])
        XCTAssertEqual(try place(.end).map(\.weight), [nil, "bold", nil])
        XCTAssertEqual(Set(try place(.middle).map(\.anchor)), ["start"])
        XCTAssertEqual(Set(try place(.middle).map(\.y)), [7])
    }

    /// Compare what is shown and where, not how it is written: the Rust renderer uses
    /// `<tspan>` elements and other fonts.
    private func assertMatchesRust(_ cases: [String: SVGMarkup], line: UInt = #line) throws {
        let expected = try RenderGoldens.helpers()
        for (name, markup) in cases {
            let actual = try PlacedText.lines(in: markup.finished())
            let golden = try PlacedText.lines(in: XCTUnwrap(expected[name], name))
            XCTAssertEqual(actual.map(\.text), golden.map(\.text), name, line: line)
            for (actual, golden) in zip(actual, golden) {
                XCTAssertEqual(actual.x, golden.x, accuracy: 0.001, name, line: line)
                // Rust rounds each shift to two decimals, and they add up.
                XCTAssertEqual(actual.y, golden.y, accuracy: 0.03, name, line: line)
                XCTAssertEqual(
                    [actual.anchor, actual.size, actual.color, actual.weight ?? ""],
                    [golden.anchor, golden.size, golden.color, golden.weight ?? ""], name, line: line
                )
            }
        }
    }
}
