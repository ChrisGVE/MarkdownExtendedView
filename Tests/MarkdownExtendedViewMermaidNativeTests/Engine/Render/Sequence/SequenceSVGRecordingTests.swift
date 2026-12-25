// SequenceSVGRecordingTests.swift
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
final class SequenceSVGRecordingTests: XCTestCase {
    func testFixturesMatchRust() throws {
        try check(.fixtures, count: 3)
    }

    func testGeneratedDiagramsMatchRust() throws {
        try check(.generated, count: 100)
    }

    func testEveryDetailMatchesRust() throws {
        try check(.everything, count: 3)
    }

    private func check(_ source: SequenceSVGRecording.Source, count: Int) throws {
        let recordings = try SequenceSVGRecording.all(source)
        XCTAssertEqual(recordings.count, count)
        for recording in recordings {
            let svg = try recording.render()
            try compare(svg, with: recording)

            // The step that cleans a document before it is shown must find nothing to do.
            XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, recording.name)
            let size = try XCTUnwrap(SVGSizing.intrinsicSize(fromSVG: svg), recording.name)
            XCTAssertEqual(size.width, CGFloat(recording.layout.width + 100), accuracy: 0.001, recording.name)
            XCTAssertEqual(size.height, CGFloat(recording.layout.height + 21), accuracy: 0.001, recording.name)
        }
    }

    private func compare(_ svg: String, with recording: SequenceSVGRecording) throws {
        let actual = try DrawnElement.elements(of: svg, layout: recording.layout)
        let expected = try DrawnElement.elements(of: recording.svg, layout: recording.layout)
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
