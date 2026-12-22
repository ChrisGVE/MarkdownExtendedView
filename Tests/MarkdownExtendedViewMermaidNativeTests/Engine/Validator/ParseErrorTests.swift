// ParseErrorTests.swift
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

/// The Rust renderer's integration tests of malformed sources.
final class ParseErrorTests: XCTestCase {

    private func parseError(_ source: String, line: UInt = #line) -> MermaidParseError? {
        do {
            _ = try MermaidParser.parse(source)
            XCTFail("the source was accepted", line: line)
        } catch let MermaidError.parse(error) {
            return error
        } catch {
            XCTFail("unexpected error \(error)", line: line)
        }
        return nil
    }

    // MARK: Invalid directives

    private func assertInvalidDirective(_ source: String, name: String, line: UInt = #line) {
        guard case let .invalidDirective(_, _, directive, _) = parseError(source, line: line) else {
            return XCTFail("not an invalid directive", line: line)
        }
        XCTAssertEqual(directive, name, line: line)
    }

    func testDirectiveWithMalformedJSON() {
        assertInvalidDirective("%%{init: {theme dark}}%%\nflowchart LR", name: "init")
    }

    func testDirectiveWithoutColon() {
        assertInvalidDirective("%%{init}%%\nflowchart LR\n", name: "unknown")
    }

    func testDirectiveWithoutClosingFence() {
        assertInvalidDirective("%%{init: {\"theme\": \"dark\"}\nflowchart LR\n", name: "unknown")
    }

    func testDirectiveWithEmptyBody() {
        assertInvalidDirective("%%{init: }%%\nflowchart LR\n", name: "init")
    }

    func testDirectiveWithMalformedNestedJSON() {
        assertInvalidDirective(
            "%%{init: {\"theme\": \"dark\", \"themeVariables\": {primaryColor}}}%%\nflowchart LR",
            name: "init"
        )
    }

    // MARK: Unclosed subgraphs

    func testUnclosedSubgraphs() {
        for source in [
            "flowchart LR\nsubgraph S\n  A --> B\n",
            "flowchart LR\nsubgraph Outer\n  subgraph Inner\n    A --> B\nend\n",
            "flowchart LR\nsubgraph A\nsubgraph B\n",
            "flowchart TD\nsubgraph DataFlow\n  Input --> Process\n  Process --> Output\n",
            "flowchart LR\nsubgraph \"My Title\"\n  A --> B\n",
        ] {
            XCTAssertEqual(parseError(source), .unclosedSubgraph(openedAt: 2), source)
        }
    }

    // MARK: Unexpected tokens

    private func assertUnexpected(
        _ source: String, found: String, expected: String, at place: (Int, Int), line: UInt = #line
    ) {
        XCTAssertEqual(
            parseError(source, line: line),
            .unexpectedToken(line: place.0, col: place.1, found: found, expected: expected),
            line: line
        )
    }

    func testEndWithoutSubgraph() {
        assertUnexpected("flowchart LR\nA --> B\nend\n", found: "end", expected: "matching subgraph", at: (3, 1))
        assertUnexpected(
            "sequenceDiagram\nAlice->>Bob: hi\nend\n",
            found: "end", expected: "matching subgraph", at: (3, 1)
        )
    }

    func testLeadingArrows() {
        for (statement, arrow) in [("--> B", "-->"), ("==> X", "==>"), ("-.-> Y", "-.->")] {
            assertUnexpected("flowchart LR\n\(statement)\n", found: arrow, expected: "node identifier", at: (2, 1))
        }
    }

    func testUnbalancedQuotesInClick() {
        for link in ["\"https://example.com", "\"https://a\" \"tooltip"] {
            assertUnexpected(
                "flowchart LR\nA --> B\nclick A \(link)\n",
                found: "\"", expected: "matching double quote", at: (3, 9)
            )
        }
    }

    // MARK: Unknown participants

    func testUnknownParticipants() {
        for (body, name, line) in [
            ("participant Alice\nparticipant Bob\nAlice->>Carol: hi\n", "Carol", 4),
            ("participant Alice\nparticipant Bob\nCarol->>Bob: hi\n", "Carol", 4),
            ("participant A\nparticipant B\nA->>B: ok\nA->>C: bad\n", "C", 5),
            ("actor Alice\nactor Bob\nAlice->>Charlie: hi\n", "Charlie", 4),
        ] {
            XCTAssertEqual(
                parseError("sequenceDiagram\n\(body)"),
                .unknownParticipant(name: name, line: line, candidates: []), body
            )
        }
    }

    func testUnknownParticipantWithSimilarCandidate() {
        XCTAssertEqual(
            parseError("sequenceDiagram\nparticipant Alice\nparticipant Alicia\nAlice->>Alicee: typo\n"),
            .unknownParticipant(name: "Alicee", line: 4, candidates: ["Alice"])
        )
    }

    // MARK: Valid sources

    func testValidFlowchart() {
        XCTAssertNoThrow(try MermaidParser.parse("flowchart LR\nA --> B\n"))
    }
}
