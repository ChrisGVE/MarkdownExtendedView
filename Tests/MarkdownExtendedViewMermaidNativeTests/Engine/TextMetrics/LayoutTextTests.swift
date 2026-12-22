// LayoutTextTests.swift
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

final class LayoutTextTests: XCTestCase {

    // MARK: - Tests of the Rust renderer

    func testSplitLinesHandlesLineBreakTags() {
        XCTAssertEqual(LayoutText.splitLines("a<br/>b"), ["a", "b"])
        XCTAssertEqual(LayoutText.splitLines("a<br>b"), ["a", "b"])
        XCTAssertEqual(LayoutText.splitLines("a\\nb"), ["a", "b"])
    }

    func testSplitLinesTrimsWhiteSpace() {
        XCTAssertEqual(LayoutText.splitLines("  hello  \n  world  "), ["hello", "world"])
    }

    func testFactorsArePositive() {
        for scalar: Unicode.Scalar in ["a", "Z", " ", "0", "@", "\u{4E2D}"] {
            XCTAssertGreaterThan(LayoutText.charWidthFactor(of: scalar), 0)
        }
    }

    func testCJKIsOneEmWide() {
        for scalar: Unicode.Scalar in ["中", "あ", "한", "。", "Ａ"] {
            XCTAssertEqual(LayoutText.charWidthFactor(of: scalar), 1)
        }
    }

    func testEmojiIsOneEmWide() {
        for text in ["🙂", "🚀", "☀", "❤"] {
            XCTAssertEqual(LayoutText.fallbackTextWidth(text, fontSize: 16), 16, text)
        }
    }

    func testEmojiSequenceIsOneWideGlyph() {
        for text in ["👍🏽", "👨‍👩‍👧‍👦", "🇨🇳", "1️⃣"] {
            XCTAssertEqual(LayoutText.fallbackTextWidth(text, fontSize: 16), 16, text)
        }
    }

    func testEstimatedWidthScalesWithTheFontSize() {
        let small = LayoutText.fallbackTextWidth("Hello", fontSize: 16)
        let large = LayoutText.fallbackTextWidth("Hello", fontSize: 32)
        XCTAssertEqual(large, small * 2, accuracy: 0.01)
    }

    func testShortTextIsNotWrapped() {
        let lines = LayoutText.wrapLine(
            "short", maxWidth: 1000, fontSize: 16, fontFamily: "sans-serif", fastMetrics: true
        )
        XCTAssertEqual(lines.count, 1)
    }

    func testLongTextIsWrapped() {
        let lines = LayoutText.wrapLine(
            "this is a rather long line that should be wrapped",
            maxWidth: 100, fontSize: 16, fontFamily: "sans-serif", fastMetrics: true
        )
        XCTAssertGreaterThan(lines.count, 1)
    }

    func testLabelGivesABlockWithASize() {
        let block = LayoutText.measureLabel(
            "Hello world", theme: .plain(fontSize: 14), config: LayoutConfig()
        )
        XCTAssertFalse(block.lines.isEmpty)
        XCTAssertGreaterThan(block.width, 0)
        XCTAssertGreaterThan(block.height, 0)
    }

    func testEmptyLabelGivesOneLine() {
        let block = LayoutText.measureLabel(
            "", theme: .plain(fontSize: 14), config: LayoutConfig()
        )
        XCTAssertEqual(block.lines, [""])
    }

    // MARK: - Measurement rules

    func testThemeSizesBelow16AreMeasuredAt16() {
        let config = LayoutConfig()
        let small = LayoutText.measureLabel("Label", theme: .plain(fontSize: 9), config: config)
        let base = LayoutText.measureLabel("Label", theme: .plain(fontSize: 16), config: config)
        let large = LayoutText.measureLabel("Label", theme: .plain(fontSize: 20), config: config)
        XCTAssertEqual(small, base)
        XCTAssertGreaterThan(large.width, base.width)
    }

    func testNarrowLettersGetTheWidthOfAverageOnes() {
        let block = LayoutText.measureLabel(
            "llll", theme: .plain(fontSize: 16), config: LayoutConfig()
        )
        let average = LayoutText.averageCharacterWidth(
            fontFamily: "", fontSize: 16, fastMetrics: false
        )
        XCTAssertEqual(block.width, 4 * average)
    }

    func testUnusableFontFallsBackToTheFactors() {
        let measurer = TextMeasurer(loadFont: { throw FontError.undecodable })
        for text in ["Hello", "é\t中\n🙂"] {
            XCTAssertEqual(
                LayoutText.textWidth(
                    text, fontSize: 16, fontFamily: "", fastMetrics: false, measurer: measurer
                ),
                LayoutText.fallbackTextWidth(text, fontSize: 16)
            )
        }
        XCTAssertEqual(
            LayoutText.averageCharacterWidth(
                fontFamily: "", fontSize: 16, fastMetrics: false, measurer: measurer
            ),
            Float(16) * 0.56
        )
    }

    // MARK: - Display math

    private func plainMath(_ source: String) -> String {
        PlainMathRenderer.render(ScalarText(source)).string
    }

    /// Nested groups must not use the stack: this thread has a very small one.
    func testDeeplyNestedMathNeedsNoStack() {
        let depth = 400
        let source = String(repeating: "\\sqrt{", count: depth) + "x"
            + String(repeating: "}", count: depth)
        let expected = String(repeating: "√(", count: depth) + "x"
            + String(repeating: ")", count: depth)
        let done = expectation(description: "rendered")
        let thread = Thread {
            XCTAssertEqual(self.plainMath(source), expected)
            done.fulfill()
        }
        thread.stackSize = 64 * 1024
        thread.start()
        wait(for: [done], timeout: 60)
    }

    // MARK: - Hostile labels

    /// Without a limit these take minutes at this length.
    func testDeeplyNestedMathIsReadQuickly() {
        for unit in ["\\sqrt{", "x^{", "\\frac{", "{"] {
            for closing in ["", "}"] {
                let count = 16_384 / (unit.utf8.count + closing.utf8.count)
                let label = "$$" + String(repeating: unit, count: count)
                    + String(repeating: closing, count: count) + "$$"
                let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                _ = LayoutText.splitLines(label)
                let seconds = Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1e9
                XCTAssertLessThan(seconds, 10, unit + closing)
            }
        }
    }

    func testGroupsBelowTheDepthLimitLoseOnlyTheirBraces() {
        let depth = PlainMathRenderer.maxDepth
        func nested(_ levels: Int) -> String {
            String(repeating: "\\sqrt{", count: levels) + "x" + String(repeating: "}", count: levels)
        }
        let deepest = String(repeating: "√(", count: depth) + "x" + String(repeating: ")", count: depth)
        XCTAssertEqual(LayoutText.splitLines("$$\(nested(depth))$$"), [deepest])
        XCTAssertEqual(LayoutText.splitLines("$$\(nested(depth + 1))$$"), [deepest])
    }
}
