// MathCancellationTests.swift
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

final class MathCancellationTests: XCTestCase {

    /// The text of the innermost group is read again at every level around it, so the label
    /// takes long, and all of that must end soon after a cancellation.
    func testNestedMathStopsWhenCancelled() async {
        let depth = 200
        let label = "$$" + String(repeating: "^{", count: depth) + String(repeating: "x ", count: 2_000)
            + String(repeating: "}", count: depth) + "$$"
        let share = await ProcessorTime.shareWhenCancelled { _ = LayoutText.splitLines(label) }
        XCTAssertLessThan(share, 0.2)
    }

    /// What is left of an interrupted label must not reach a picture.
    func testRenderOfInterruptedMathIsCancelled() async {
        let label = "$$" + String(repeating: "^{", count: 200) + "x" + String(repeating: "}", count: 200) + "$$"
        for source in ["flowchart LR\nA[\"\(label)\"]", "flowchart LR\nA -->|\"\(label)\"| B"] {
            let result = await Task {
                try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern), font: TextMeasurer {
                    withUnsafeCurrentTask { $0?.cancel() }
                    return try EmbeddedFont.bytes()
                })
            }.result
            XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
        }
    }
}
