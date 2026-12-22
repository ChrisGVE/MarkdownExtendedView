// ScalarTextTests.swift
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

/// Checks the text helpers where Swift's own functions differ from those that the
/// Rust renderer calls.
final class ScalarTextTests: XCTestCase {

    func testLinesEndAtLineFeedOnly() {
        for (text, expected) in [
            ("a\r\nb\n", ["a", "b"]), ("a\rb", ["a\rb"]), ("a\n\nb", ["a", "", "b"]),
            ("a\r\r\n", ["a\r"]), ("a\r", ["a\r"]), ("\n", [""]), ("", []), ("a\u{2028}b", ["a\u{2028}b"]),
        ] {
            XCTAssertEqual(ScalarText(text).lines().map(\.string), expected, text.debugDescription)
        }
    }

    func testTrimming() {
        XCTAssertEqual(ScalarText("\u{3000} \u{0B}a b\u{85}\u{A0}\r\n").trimmed().string, "a b")
        XCTAssertEqual(ScalarText("\u{200B}a\u{FEFF}").trimmed().count, 3)
        XCTAssertEqual(ScalarText(" \t ").trimmed().count, 0)
        XCTAssertEqual(ScalarText("''a'b'").trimmed(of: "'").string, "a'b")
        XCTAssertEqual(ScalarText("''").trimmed(of: "'").count, 0)
        XCTAssertEqual(ScalarText("2pxpx").trimmedEnd(of: "px").string, "2")
    }

    func testMatchingComparesScalarsNotCharacters() {
        XCTAssertTrue(ScalarText("e\u{301}x").hasPrefix("e"))
        XCTAssertFalse(ScalarText("e\u{301}").equals("\u{E9}"))
        XCTAssertTrue(ScalarText("SubGraph").equalsIgnoringASCIICase("subgraph"))
        XCTAssertFalse(ScalarText("\u{212A}").equalsIgnoringASCIICase("k"))
    }

    func testSplitting() {
        XCTAssertEqual(ScalarText(" a\u{2003}b\t\nc ").words().map(\.string), ["a", "b", "c"])
        XCTAssertEqual(ScalarText(",a,").pieces { $0 == "," }.map(\.string), ["", "a", ""])
        XCTAssertEqual(ScalarText("a:b:c").pieces(limit: 2) { $0 == ":" }.map(\.string), ["a", "b:c"])
        let halves = ScalarText("---->x").splitOnce("-->")
        XCTAssertEqual(halves?.before.string, "--")
        XCTAssertEqual(halves?.after.string, "x")
        XCTAssertNil(ScalarText("--").splitOnce("-->"))
    }

    func testWordScalars() {
        for scalar in ["a", "Z", "0", "_", "é", "日", "\u{301}", "\u{200D}", "٣", "ⅷ"] as [Unicode.Scalar] {
            XCTAssertTrue(scalar.isWord, "\(scalar.value)")
        }
        for scalar in ["-", ".", " ", "🎵", "½", "\u{2028}"] as [Unicode.Scalar] {
            XCTAssertFalse(scalar.isWord, "\(scalar.value)")
        }
    }

    func testNumbers() {
        for (text, value) in [
            ("1", 1), ("+.5", 0.5), ("5.", 5), ("-1e2", -100), ("1e400", .infinity),
            ("iNF", .infinity), ("-infinity", -.infinity),
        ] as [(String, Float)] {
            XCTAssertEqual(NumberSyntax.float(ScalarText(text)), value, text)
        }
        XCTAssertEqual(NumberSyntax.float(ScalarText("NaN"))?.isNaN, true)
        for text in ["", ".", "0x10", "1e", " 1", "1 ", "+-1", "infinit", "1_0", "nan(1)", "٣"] {
            XCTAssertNil(NumberSyntax.float(ScalarText(text)), text)
        }
        XCTAssertEqual(NumberSyntax.index(ScalarText("+07")), 7)
        for text in ["-0", "-1", "", "+", "1.0", "99999999999999999999999"] {
            XCTAssertNil(NumberSyntax.index(ScalarText(text)), text)
        }
    }

    // MARK: Brackets

    func testSplitOnAmpersand() {
        for (list, expected) in [
            ("A & B & C", ["A", "B", "C"]), ("A[\"foo & bar\"]", ["A[\"foo & bar\"]"]),
            ("A[\"foo & bar\"] & B", ["A[\"foo & bar\"]", "B"]),
        ] {
            XCTAssertEqual(BracketMask.splitOnAmpersand(ScalarText(list)).map(\.string), expected)
        }
    }

    func testMaskKeepsPositions() {
        let line = ScalarText("Speaker[\"🔊 -->\"] --> B")
        let masked = BracketMask.mask(line)
        XCTAssertEqual(masked.count, line.count)
        XCTAssertEqual(FlowchartEdgePatterns.arrows(in: masked).count, 1)
    }
}
