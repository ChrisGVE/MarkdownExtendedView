// FloatTextTests.swift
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

/// `ColorMathTests` compares the same spellings, inside `hsl(...)`, with the Rust
/// renderer.
final class FloatTextTests: XCTestCase {

    func testReadsDecimalNumbers() {
        let numbers: [(text: Substring, value: Float)] = [
            ("+1", 1), (".5", 0.5), ("1.", 1), ("1e2", 100), ("2E1", 20), ("3e-1", 0.3), ("1e+1", 10), ("16777217", 16_777_216),
            ("1e39", .infinity), ("1e-50", 0), ("inf", .infinity), ("-Infinity", -.infinity),
        ]
        for (text, value) in numbers {
            XCTAssertEqual(FloatText.parse(text), value, String(text))
        }
        XCTAssertEqual(FloatText.parse("-0")?.sign, .minus)
        XCTAssertEqual(FloatText.parse("NaN")?.isNaN, true)
    }

    func testRefusesOtherSpellings() {
        let refused: [Substring] = [
            "", ".", "+", "--1", "1.2.3", "1e", "e1", "1 0", "2 ", "1_0", "0x10", "0x1p3", "1f", "infin", "nan(1)", "\u{661}",
        ]
        for text in refused {
            XCTAssertNil(FloatText.parse(text), String(text))
        }
    }

    func testTrimmingRemovesUnicodeWhiteSpaceAtTheEndsOnly() {
        XCTAssertEqual(FloatText.trimmed("\u{A0}\t a b\u{3000}\r\n"), "a b")
        XCTAssertEqual(FloatText.trimmed(" \n"), "")
        XCTAssertEqual(FloatText.trimmed(""), "")
        // A zero-width space is not white space in Unicode.
        XCTAssertEqual(FloatText.trimmed("\u{200B}1"), "\u{200B}1")
    }
}
