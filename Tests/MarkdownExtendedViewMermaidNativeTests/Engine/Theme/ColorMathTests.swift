// ColorMathTests.swift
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

/// Compares colour reading and adjusting with the Rust renderer, on valid and on
/// malformed colours.
final class ColorMathTests: XCTestCase {

    private struct Case {
        let line: String
        let color: String
        /// Hue, saturation and lightness to add.
        let shift: [Float]
        /// Hue, saturation and lightness read from the colour.
        let parsed: [Float]?
        let adjusted: String
    }

    func testReadingMatchesRust() throws {
        for testCase in try Self.cases() {
            let hsl = ColorMath.parseColorToHSL(testCase.color)
            let actual = hsl.map { [$0.hue, $0.saturation, $0.lightness].map(Self.comparable) }
            XCTAssertEqual(actual, testCase.parsed?.map(Self.comparable), testCase.line)
        }
    }

    func testAdjustingMatchesRust() throws {
        for testCase in try Self.cases() {
            let actual = ColorMath.adjustColor(
                testCase.color,
                hue: testCase.shift[0],
                saturation: testCase.shift[1],
                lightness: testCase.shift[2]
            )
            // Compare bytes: `==` on strings ignores Unicode composition.
            XCTAssertEqual(Array(actual.utf8), Array(testCase.adjusted.utf8), "\(testCase.line) gave \(actual)")
        }
    }

    func testHexRefusesMultibyteText() {
        XCTAssertNil(ColorMath.parseColorToHSL("#\u{1000}"))
        XCTAssertNil(ColorMath.parseColorToHSL("#a\u{FF}bcd"))
        XCTAssertNil(ColorMath.parseColorToHSL("#abcde\u{100}f"))
    }

    /// Every bit counts, except that all not-a-number values are the same.
    private static func comparable(_ value: Float) -> UInt32 {
        value.isNaN ? Float.nan.bitPattern : value.bitPattern
    }

    private static func cases() throws -> [Case] {
        let cases = try ColorMathGolden.cases.split(separator: "\n").map { line in
            let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [Any])
            return Case(
                line: String(line),
                color: try XCTUnwrap(fields[0] as? String),
                shift: try fields[1...3].map { try XCTUnwrap(Float(XCTUnwrap($0 as? String))) },
                parsed: try (fields[4] as? String)?.split(separator: " ").map { try XCTUnwrap(Float($0)) },
                adjusted: try XCTUnwrap(fields[5] as? String)
            )
        }
        XCTAssertGreaterThan(cases.count, 500)
        return cases
    }
}
