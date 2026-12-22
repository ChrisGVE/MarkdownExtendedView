// GoldenTextMetricsTests.swift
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

/// Compares widths, wrapping and label sizes with the Rust renderer, bit for bit.
final class GoldenTextMetricsTests: XCTestCase {

    private struct Case: Decodable {
        let op: String
        var text: String?
        var size: UInt32?
        var maxChars: Int?
        var maxWidth: UInt32?
        var lineHeight: UInt32?
        var isFast: Bool?
        var wrap: Bool?
        // Results
        var glyphs: UInt32?
        var fast: UInt32?
        var factors: UInt32?
        var limit: UInt32?
        var fastLimit: UInt32?
        var lines: [String]?
        var width: UInt32?
        var height: UInt32?
    }

    /// The cases of one kind, of which there must be `count`.
    private func cases(_ op: String, expecting count: Int) throws -> [Case] {
        let decoder = JSONDecoder()
        let all = try GoldenTextMetrics.cases
            .split(separator: "\n")
            .map { try decoder.decode(Case.self, from: Data($0.utf8)) }
        let selected = all.filter { $0.op == op }
        XCTAssertEqual(selected.count, count)
        return selected
    }

    private func number(_ bits: UInt32?) throws -> Float {
        Float(bitPattern: try XCTUnwrap(bits))
    }

    private func assertSame(
        _ actual: Float, _ bits: UInt32?, _ message: @autoclosure () -> String,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let expected = try number(bits)
        // The bits of a result that is not a number mean nothing.
        if expected.isNaN && actual.isNaN { return }
        XCTAssertEqual(
            actual.bitPattern, expected.bitPattern,
            "\(actual) instead of \(expected): \(message())", file: file, line: line
        )
    }

    /// Compares scalars, since `==` on strings also accepts equivalent characters.
    private func assertSame(
        _ actual: [String], _ expected: [String]?, _ message: @autoclosure () -> String,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        XCTAssertEqual(
            actual.map { Array($0.unicodeScalars) },
            expected?.map { Array($0.unicodeScalars) },
            message(), file: file, line: line
        )
    }

    func testWidths() throws {
        for test in try cases("width", expecting: 265) {
            let text = try XCTUnwrap(test.text)
            let size = try number(test.size)
            for (fast, expected) in [(false, test.glyphs), (true, test.fast)] {
                let width = LayoutText.textWidth(
                    text, fontSize: size, fontFamily: "sans-serif", fastMetrics: fast
                )
                try assertSame(width, expected, "\(text.debugDescription) at \(size), \(fast)")
            }
            try assertSame(
                LayoutText.fallbackTextWidth(text, fontSize: size), test.factors,
                "\(text.debugDescription) at \(size), factors"
            )
        }
    }

    func testAverageWidths() throws {
        for test in try cases("average", expecting: 36) {
            let size = try number(test.size)
            let count = try XCTUnwrap(test.maxChars)
            for (fast, average, limit) in [
                (false, test.glyphs, test.limit), (true, test.fast, test.fastLimit),
            ] {
                try assertSame(
                    LayoutText.averageCharacterWidth(
                        fontFamily: "serif", fontSize: size, fastMetrics: fast
                    ),
                    average, "average at \(size), \(fast)"
                )
                try assertSame(
                    LayoutText.maxLabelWidth(
                        maxCharacters: count, fontSize: size, fontFamily: "serif",
                        fastMetrics: fast
                    ),
                    limit, "\(count) characters at \(size), \(fast)"
                )
            }
        }
    }

    func testWrapping() throws {
        for test in try cases("wrap", expecting: 65) {
            let text = try XCTUnwrap(test.text)
            let lines = LayoutText.wrapLine(
                text,
                maxWidth: try number(test.maxWidth),
                fontSize: try number(test.size),
                fontFamily: "sans-serif",
                fastMetrics: try XCTUnwrap(test.isFast)
            )
            assertSame(lines, test.lines, text)
        }
    }

    func testSplittingAndDisplayMath() throws {
        for test in try cases("split", expecting: 85) {
            let text = try XCTUnwrap(test.text)
            assertSame(LayoutText.splitLines(text), test.lines, text)
        }
    }

    // MARK: - Labels

    private func config(of test: Case) throws -> LayoutConfig {
        var config = LayoutConfig()
        config.maxLabelWidthChars = try XCTUnwrap(test.maxChars)
        config.labelLineHeight = try number(test.lineHeight)
        config.fastTextMetrics = try XCTUnwrap(test.isFast)
        return config
    }

    private func assertSame(_ block: TextBlock, _ test: Case) throws {
        let label = "\(test.op) \((test.text ?? "").debugDescription) at \(try number(test.size))"
        assertSame(block.lines, test.lines, label)
        try assertSame(block.width, test.width, "width of \(label)")
        try assertSame(block.height, test.height, "height of \(label)")
    }

    func testLabelsInTheFontOfTheTheme() throws {
        for test in try cases("label", expecting: 60) {
            let block = LayoutText.measureLabel(
                try XCTUnwrap(test.text),
                theme: .plain(fontSize: try number(test.size)),
                config: try config(of: test)
            )
            try assertSame(block, test)
        }
    }

    func testLabelsAtAGivenSize() throws {
        for test in try cases("labelAtSize", expecting: 48) {
            let block = LayoutText.measureLabel(
                try XCTUnwrap(test.text),
                fontSize: try number(test.size),
                config: try config(of: test),
                wrap: try XCTUnwrap(test.wrap),
                fontFamily: "a"
            )
            try assertSame(block, test)
        }
    }

    func testLabelsAtAGivenWidth() throws {
        for test in try cases("labelAtWidth", expecting: 24) {
            let block = LayoutText.measureLabel(
                try XCTUnwrap(test.text),
                fontSize: try number(test.size),
                maxWidth: try number(test.maxWidth),
                config: try config(of: test),
                wrap: try XCTUnwrap(test.wrap),
                fontFamily: "a"
            )
            try assertSame(block, test)
        }
    }
}
