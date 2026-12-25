// PreflightValidatorTests.swift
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

final class PreflightValidatorTests: XCTestCase {

    private struct Recording: Decodable {
        var source: String
        var result: String
    }

    private func error(of source: String) -> MermaidParseError? {
        do {
            try PreflightValidator.validate(ScalarText(source))
            return nil
        } catch {
            return error as? MermaidParseError
        }
    }

    /// The recorded source whose result differs from that of the Rust renderer, and
    /// the new result.
    ///
    /// The Rust renderer refuses the `end` of a block such as `loop`, which it takes for
    /// that of a subgraph. Its other checks find no mistake in this source.
    private static let acceptedLoop = (
        source: "sequenceDiagram\nParticipant A as \nparticipant\tB as \nx--) B:\n"
            + "alice-->>+alice:\nloop x\nA->>x\nend",
        rust: "unexpected token 'end' at 8:1; expected matching subgraph",
        result: "ok"
    )

    /// `Fixtures/Parser/validator-results.json` holds generated sources, most of
    /// them sequence diagrams with mistakes, and the results of the Rust renderer.
    func testRecordedResults() throws {
        let recordings = try ParserFixtures.decode([Recording].self, "validator-results")
        XCTAssertEqual(recordings.count, 400)
        let differing = recordings.filter { $0.source == Self.acceptedLoop.source }
        XCTAssertEqual(differing.map(\.result), [Self.acceptedLoop.rust])
        for recording in recordings {
            let isAcceptedLoop = recording.source == Self.acceptedLoop.source
            XCTAssertEqual(
                ParserOutcome.validation(recording.source),
                isAcceptedLoop ? Self.acceptedLoop.result : recording.result,
                recording.source.debugDescription
            )
        }
    }

    func testSourcesWithoutMistakes() {
        for source in [
            "", "%% just a comment\n%% and another\n",
            "%%{init: {\"theme\": \"dark\"}}%%\nflowchart LR\nA-->B",
            "%%{customdirective: {\"x\": 1}}%%\nflowchart LR",
            "flowchart LR\nsubgraph S\n  A --> B\nend\n",
            "flowchart LR\nsubgraph O\n  subgraph I\n    A --> B\n  end\nend\n",
            "flowchart LR\nA --> B\nclick A \"https://example.com\"\n",
            "sequenceDiagram\nAlice->>Bob: hi\n",
            "sequenceDiagram\nparticipant Alice\nparticipant Bob\nAlice->>Bob: hi\n",
            "sequenceDiagram\nparticipant A as Alice\nA->>A: hi\nAlice->>A: hi\n",
        ] {
            XCTAssertNil(error(of: source), source)
        }
    }

    func testPlacesAreCountedInScalars() {
        XCTAssertEqual(
            error(of: "flowchart LR\r\n\u{A0}\tclick 👩‍👧 \"x"),
            .unexpectedToken(line: 2, col: 13, found: "\"", expected: "matching double quote")
        )
        XCTAssertEqual(
            error(of: "flowchart LR\n  ==>é B"),
            .unexpectedToken(line: 2, col: 3, found: "==>é", expected: "node identifier")
        )
    }

    // MARK: Blocks of sequence diagrams

    private static let blockWords = ["alt", "opt", "loop", "par", "rect", "critical", "break", "box"]

    private func surplusEnd(line: Int) -> MermaidParseError {
        .unexpectedToken(line: line, col: 1, found: "end", expected: "matching subgraph")
    }

    func testBlocksOfSequencesAreAccepted() {
        for word in Self.blockWords {
            for opening in [word, "\(word) some text", word.uppercased(), "  \(word) %% note", "\(word)%% note"] {
                XCTAssertNil(error(of: "sequenceDiagram\n\(opening)\nA->>B: hi\nend"), opening)
            }
        }
        XCTAssertNil(error(of: "---\ntitle: T\n---\nsequenceDiagram\nloop x\nA->>B: hi\nend"))
    }

    func testNestedBlocksOfSequencesAreAccepted() {
        let opening = Self.blockWords.map { "\($0) x\n" }.joined()
        let closing = String(repeating: "end\n", count: Self.blockWords.count)
        XCTAssertNil(error(of: "sequenceDiagram\n\(opening)A->>B: hi\n\(closing)"))
        XCTAssertEqual(
            error(of: "sequenceDiagram\n\(opening)A->>B: hi\n\(closing)end"), surplusEnd(line: 19)
        )
    }

    func testSurplusEndOfASequenceIsRefused() {
        XCTAssertEqual(error(of: "sequenceDiagram\nA->>B: hi\nend"), surplusEnd(line: 3))
        XCTAssertEqual(error(of: "sequenceDiagram\nloop x\nend\nend"), surplusEnd(line: 4))
        // Neither line opens a block.
        XCTAssertEqual(error(of: "sequenceDiagram\nloops x\nend"), surplusEnd(line: 3))
        XCTAssertEqual(error(of: "sequenceDiagram\nalt: x\nend"), surplusEnd(line: 3))
    }

    /// The parser closes such a block at the end of the source. A subgraph has to be
    /// closed in every kind of diagram.
    func testBlocksOfSequencesNeedNoEnd() {
        XCTAssertNil(error(of: "sequenceDiagram\nloop x\nalt y\nA->>B: hi\nend"))
        XCTAssertEqual(
            error(of: "sequenceDiagram\nloop x\nsubgraph y\nalt z\nend"), .unclosedSubgraph(openedAt: 3)
        )
    }

    func testBlocksOfSequencesAreUnknownInOtherDiagrams() {
        for header in ["flowchart LR", "stateDiagram-v2", "classDiagram"] {
            XCTAssertEqual(error(of: "\(header)\nloop x\nend"), surplusEnd(line: 3), header)
        }
    }
}
