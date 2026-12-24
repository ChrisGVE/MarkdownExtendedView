// LongWordTests.swift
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

/// A word that is far too long for a line and has no place to break.
final class LongWordTests: XCTestCase {
    private static let word = String(repeating: "abcdefghij", count: 2000)

    private static let sources = [
        "node": "flowchart LR\nA[\(word)] --> B",
        "edge": "flowchart LR\nA -->|\(word)| B\nB -->|back| A",
        "subgraph": "flowchart LR\nsubgraph S[\(word)]\nA --> B\nend",
        "member": "classDiagram\nclass A {\n+\(word)\n}\nA <|-- B",
        "state": "stateDiagram-v2\n[*] --> \(word)",
    ]

    /// Seconds of processor time, far above what a debug build needs.
    private static let limit = 5.0

    /// What became of one render, and the processor time it took in seconds.
    private struct Outcome: Sendable {
        let result: Result<String, Error>
        let seconds: Double
    }

    /// Render every source, each in a task of its own that measures with its own font.
    private func outcomes(
        font: @escaping @Sendable () -> TextMeasurer
    ) async -> [String: Outcome] {
        await withTaskGroup(of: (String, Outcome).self) { group in
            for (name, source) in Self.sources {
                group.addTask {
                    let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                    let result = Result {
                        try MermaidEngine.renderSVG(
                            source, config: MermaidConfig(theme: .modern), font: font()
                        )
                    }
                    let time = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start
                    return (name, Outcome(result: result, seconds: Double(time) / 1e9))
                }
            }
            return await group.reduce(into: [:]) { $0[$1.0] = $1.1 }
        }
    }

    func testWordIsDrawnInTime() async throws {
        for (name, outcome) in await outcomes(font: { .shared }) {
            XCTAssertTrue(try outcome.result.get().contains(Self.word), name)
            XCTAssertLessThan(outcome.seconds, Self.limit, name)
        }
    }

    /// A diamond grows with the square of its text, so it is the largest shape of all.
    func testWordInDiamondIsDrawnInTime() throws {
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        let svg = try MermaidEngine.renderSVG(
            "flowchart LR\nA{\(Self.word)} --> B", config: MermaidConfig(theme: .modern)
        )
        let time = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start
        XCTAssertTrue(svg.contains(Self.word))
        XCTAssertLessThan(Double(time) / 1e9, Self.limit)
    }

    /// Each task is cancelled in the middle of its render, after the source is read and
    /// before anything is laid out: the engine asks for the font at that point.
    func testRenderStopsWhenItsTaskIsCancelled() async {
        let outcomes = await outcomes(font: {
            TextMeasurer {
                withUnsafeCurrentTask { $0?.cancel() }
                return try EmbeddedFont.bytes()
            }
        })
        XCTAssertEqual(outcomes.count, Self.sources.count)
        for (name, outcome) in outcomes {
            XCTAssertThrowsError(try outcome.result.get(), name) {
                XCTAssertTrue($0 is CancellationError, "\(name): \($0)")
            }
            XCTAssertLessThan(outcome.seconds, Self.limit, name)
        }
    }
}
