// TextMeasurerTests.swift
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

final class TextMeasurerTests: XCTestCase {

    // MARK: - Tests of the Rust renderer

    func testEmptyTextHasNoWidth() {
        XCTAssertEqual(
            TextMeasurer.shared.width(of: "", fontSize: 16, fontFamily: "sans-serif"), 0
        )
    }

    /// "Hello" is 5191 font units wide (H 1540, e 1260, l 569 twice, o 1253) in an
    /// em of 2048.
    func testHelloHasItsKnownWidth() throws {
        for fontSize: Float in [12, 16, 32, 2048] {
            let width = try XCTUnwrap(
                TextMeasurer.shared.width(of: "Hello", fontSize: fontSize, fontFamily: "sans-serif")
            )
            XCTAssertEqual(width, 5191 * fontSize / 2048, accuracy: 0.01)
        }
    }

    func testAllFamiliesResolveToTheEmbeddedFont() {
        let reference = TextMeasurer.shared.width(
            of: "Hello", fontSize: 16, fontFamily: "sans-serif"
        )
        let families = [
            "Inter", "'trebuchet ms'", "verdana", "arial", "monospace", "serif",
            "Some Unknown Family", "",
        ]
        for family in families {
            XCTAssertEqual(
                TextMeasurer.shared.width(of: "Hello", fontSize: 16, fontFamily: family),
                reference, family
            )
        }
    }

    // MARK: - Loading

    func testUnusableFontGivesNoWidthAndATypedError() {
        let measurer = TextMeasurer(loadFont: { [] })
        XCTAssertNil(measurer.width(of: "Hello", fontSize: 16, fontFamily: ""))
        XCTAssertNil(measurer.averageCharacterWidth(fontFamily: "", fontSize: 16))
        XCTAssertEqual(measurer.width(of: "", fontSize: 16, fontFamily: ""), 0)
        XCTAssertThrowsError(try measurer.prepare()) {
            XCTAssertEqual(
                $0 as? MermaidError,
                .internalFailure(reason: "embedded font: notTrueType")
            )
        }
    }

    func testFontIsLoadedOnceAndOnlyWhenNeeded() throws {
        let loads = LoadCounter()
        let measurer = TextMeasurer(loadFont: {
            loads.increment()
            return try EmbeddedFont.bytes()
        })
        XCTAssertEqual(measurer.width(of: "", fontSize: 16, fontFamily: ""), 0)
        XCTAssertEqual(loads.count, 0)
        try measurer.prepare()
        try measurer.prepare()
        XCTAssertNotNil(measurer.width(of: "Hello", fontSize: 16, fontFamily: ""))
        XCTAssertEqual(loads.count, 1)
    }

    /// Many tasks fill the caches of one measurer at once.
    func testConcurrentMeasurementsAgree() async {
        let texts = (0..<64).map { "é\($0) ü中\u{1F680} \(String(repeating: "ñ—", count: $0))" }
        let measurer = TextMeasurer()
        let expected = texts.map { text in
            TextMeasurer().width(of: text, fontSize: 14, fontFamily: "")
        }
        await withTaskGroup(of: (Int, Float?).self) { group in
            for round in 0..<8 {
                for index in texts.indices {
                    group.addTask {
                        let position = (index + round) % texts.count
                        let width = measurer.width(
                            of: texts[position], fontSize: 14, fontFamily: ""
                        )
                        return (position, width)
                    }
                }
            }
            for await (position, width) in group {
                XCTAssertEqual(width, expected[position])
            }
        }
    }
}

/// Counts calls made from any thread.
private final class LoadCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    var count: Int { lock.withLock { value } }
    func increment() { lock.withLock { value += 1 } }
}
