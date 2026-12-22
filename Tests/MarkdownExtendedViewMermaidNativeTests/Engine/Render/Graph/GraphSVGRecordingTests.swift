// GraphSVGRecordingTests.swift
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

/// Compares whole diagrams with the documents of the Rust renderer, element by element.
final class GraphSVGRecordingTests: XCTestCase {
    func testDrawingsMatchRust() throws {
        let recordings = try GraphRecording.all()
        XCTAssertEqual(recordings.count, 20)
        for recording in recordings {
            let layout = recording.layout
            let svg = try GraphSVG.render(layout, theme: recording.theme, config: LayoutConfig())
            let actual = try DrawnElement.elements(of: svg, layout: layout)
            let expected = try DrawnElement.elements(of: recording.svg, layout: layout)
            XCTAssertGreaterThan(expected.count, 10, recording.name)
            XCTAssertEqual(actual.count, expected.count, recording.name)
            let difference = zip(actual, expected).enumerated().first { $0.element.0 != $0.element.1 }
            if let difference {
                XCTFail("""
                    \(recording.name), element \(difference.offset):
                    \(difference.element.0)
                    but Rust draws
                    \(difference.element.1)
                    """)
            }
        }
    }

    /// The step that cleans a document before it is shown must find nothing to do.
    func testNothingIsLostOnDisplay() throws {
        for recording in try GraphRecording.all() {
            let svg = try GraphSVG.render(recording.layout, theme: recording.theme, config: LayoutConfig())
            XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, recording.name)
            let size = try XCTUnwrap(SVGSizing.intrinsicSize(fromSVG: svg), recording.name)
            XCTAssertEqual(size.width, CGFloat(recording.layout.width), accuracy: 0.001, recording.name)
            XCTAssertEqual(size.height, CGFloat(recording.layout.height), accuracy: 0.001, recording.name)
        }
    }
}
