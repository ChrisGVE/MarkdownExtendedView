// SequenceBranchTests.swift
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

final class SequenceBranchTests: XCTestCase {

    /// Reading a branch takes no longer when its frame has many already. Outside of a frame
    /// the same lines are read as well, but have no effect.
    func testManyBranchesAreReadInLinearTime() throws {
        let count = 20_000
        for (frame, branch) in [("alt", "else"), ("par", "and"), ("critical", "option")] {
            let lines = String(repeating: "\(branch)\n", count: count)
            let inFrame = ScalarText("sequenceDiagram\n\(frame)\n\(lines)end")
            let outside = ScalarText("sequenceDiagram\n\(lines)\(frame)\nend")
            // A disturbed measurement gets two more chances; quadratic time fails all, because
            // it takes four times as long in the frame.
            let isLinear = try (0..<3).contains { _ in
                let time = try secondsToRead(inFrame, sectionCount: count + 1)
                return time < 2 * (try secondsToRead(outside, sectionCount: 1))
            }
            XCTAssertTrue(isLinear, branch)
        }
    }

    /// Read `text`, a diagram with one frame.
    private func secondsToRead(_ text: ScalarText, sectionCount: Int) throws -> Double {
        var frames: [SequenceFrame] = []
        let seconds = try ProcessorTime.seconds { frames = try SequenceParser.parse(text).graph.sequenceFrames }
        XCTAssertEqual(frames.map(\.sections.count), [sectionCount])
        return seconds
    }
}
