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

    /// `Fixtures/Parser/validator-results.json` holds generated sources, most of
    /// them sequence diagrams with mistakes, and the results of the Rust renderer.
    func testRecordedResults() throws {
        let recordings = try ParserFixtures.decode([Recording].self, "validator-results")
        XCTAssertEqual(recordings.count, 400)
        for recording in recordings {
            XCTAssertEqual(
                ParserOutcome.validation(recording.source), recording.result,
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

    /// The Rust renderer has the same defect: it takes the `end` of a sequence
    /// block for that of a subgraph.
    func testBlocksOfSequencesAreRejected() {
        XCTAssertEqual(
            error(of: "sequenceDiagram\nloop often\nA->>B: hi\nend"),
            .unexpectedToken(line: 4, col: 1, found: "end", expected: "matching subgraph")
        )
    }
}
