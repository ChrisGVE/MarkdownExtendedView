// ParserRobustnessTests.swift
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

/// Feeds the parser damaged and oversized sources.
final class ParserRobustnessTests: XCTestCase {

    private struct Recording: Decodable {
        var source: String
        var result: String
    }

    /// `Fixtures/Parser/mutated-flowcharts.json` holds random mutations of the
    /// flowchart fixtures with the results of the Rust renderer.
    func testMutatedFixturesGiveTheRecordedResults() throws {
        let recordings = try ParserFixtures.decode([Recording].self, "mutated-flowcharts")
        XCTAssertGreaterThan(recordings.count, 300)
        for recording in recordings {
            let isRecognised = DiagramKindDetector.kind(of: ScalarText(recording.source)) != nil
            let expected = isRecognised ? recording.result : "unsupported"
            XCTAssertEqual(ParserOutcome.checked(recording.source), expected, recording.source)
        }
    }

    /// Mutate every fixture many times, the same way in each run. Any typed error
    /// is fine, a crash is not.
    func testMutationsNeverCrash() throws {
        let fragments = [
            "-->", "-.->", "==>", "--", "-", "o", "x", "<", ">", "|", "\"", "'", "\\", "[", "]", "(", ")",
            "{", "}", "/", "&", ";", ":", ":::", "%%", "%%{init:", "}%%", " ", "\n", "\r\n", "\r", "end",
            "subgraph ", "é", "e\u{301}", "👩‍👩‍👧", "\u{2028}", "\u{0}", "0", "px", ",", "~~~",
        ].map { Array($0.unicodeScalars) }
        var random = SplitMix64(state: 0x5EED)
        for (name, source) in try ParserFixtures.sources().sorted(by: { $0.key < $1.key }) {
            for _ in 0..<60 {
                var scalars = Array(source.unicodeScalars)
                for _ in 0..<Int.random(in: 1...6, using: &random) {
                    let start = Int.random(in: 0...scalars.count, using: &random)
                    let end = min(scalars.count, start + Int.random(in: 0...6, using: &random))
                    let fragment = fragments.randomElement(using: &random) ?? []
                    scalars.replaceSubrange(start..<end, with: Bool.random(using: &random) ? fragment : [])
                }
                let mutated = ScalarText(scalars).string
                do {
                    _ = try MermaidParser.parse(mutated)
                } catch {
                    XCTAssertTrue(error is MermaidError, "\(name): \(error)")
                }
                do {
                    _ = try MermaidParser.parseUnchecked(ScalarText(mutated))
                } catch {
                    XCTAssertTrue(error is MermaidError || error is MermaidSyntaxError, "\(name): \(error)")
                }
            }
        }
    }

    /// Repetitions that make a naive parser take quadratic time: at a quarter of
    /// the largest source size it would run for minutes in a debug build.
    func testLongSourcesAreParsedInLinearTime() {
        let shapes: [(head: String, unit: String, tail: String)] = [
            ("flowchart LR\nA", "-->A", ""), ("flowchart LR\nA ", "-", " B"),
            ("flowchart LR\nA ", "-- \"", "B"), ("flowchart LR\nA -->|", "|-->", "B"),
            ("flowchart LR\nA", " ", "-->"), ("flowchart LR\nA", "[", ""),
            ("flowchart LR\n", "A;", ""), ("flowchart LR\nA ", "-.", "B"),
            ("flowchart LR\nA", ":::c", ""), ("flowchart LR\nA", " & A", " --> B"),
            ("flowchart LR\n", "subgraph s\nA\nend\n", ""), ("", "%% c\n", "flowchart LR\nA"),
            ("%%{init: {", "}%%", "\nflowchart LR"), ("%%{init: {a:[", "1,", "]}}%%\nflowchart LR"),
            ("sequenceDiagram\nparticipant a\n", "a->>a: b\n", ""),
        ]
        for (head, unit, tail) in shapes {
            let room = MermaidRenderGuard.maxSourceBytes / 4 - head.utf8.count - tail.utf8.count
            let source = head + String(repeating: unit, count: room / unit.utf8.count) + tail
            let start = Date()
            _ = ParserOutcome.checked(source)
            XCTAssertLessThan(Date().timeIntervalSince(start), 20, "\(head)\(unit)")
        }
    }
}

/// A small random generator that gives the same numbers in every run.
private struct SplitMix64: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
