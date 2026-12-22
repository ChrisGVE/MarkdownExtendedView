// ParserRecordingTests.swift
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

/// Compares the parser with recorded results of the Rust renderer.
///
/// `Fixtures/Parser/flowchart-graphs.json` holds the flowchart fixtures and more
/// than 500 short sources, one or more for each form of the syntax and many
/// malformed. The results were written by a program that calls `validate`,
/// `parse_mermaid` and `parse_mermaid_strict` of the Rust renderer.
final class ParserRecordingTests: XCTestCase {

    func testFlowchartGraphs() throws {
        let recordings = try ParserFixtures.recordings("flowchart-graphs")
        XCTAssertGreaterThan(recordings.count, 500)
        XCTAssertEqual(recordings.filter { $0.name.hasPrefix("fixture ") }.count, 11)
        for recording in recordings {
            let outcome = ParserOutcome.unchecked(recording.source)
            XCTAssertEqual(outcome.result, recording.parse, recording.name)
            XCTAssertEqual(outcome.graph, recording.graph, recording.name)
        }
    }

    func testValidatorResults() throws {
        for recording in try ParserFixtures.recordings("flowchart-graphs") {
            XCTAssertEqual(ParserOutcome.validation(recording.source), recording.validate, recording.name)
        }
    }

    func testCheckedResults() throws {
        for recording in try ParserFixtures.recordings("flowchart-graphs") {
            // The Rust renderer reports a source without a header as a mistake,
            // this one as an unsupported kind.
            let isRecognised = DiagramKindDetector.kind(of: ScalarText(recording.source)) != nil
            let expected = isRecognised ? recording.strict : "unsupported"
            XCTAssertEqual(ParserOutcome.checked(recording.source), expected, recording.name)
        }
    }
}

/// Results of the parser in the wording of the recordings.
enum ParserOutcome {
    static func unchecked(_ source: String) -> (result: String, graph: [String]) {
        do {
            return ("ok", GraphDump.lines(try MermaidParser.parseUnchecked(ScalarText(source))))
        } catch {
            return (describe(error), [])
        }
    }

    static func checked(_ source: String) -> String {
        do {
            _ = try MermaidParser.parse(source)
            return "ok"
        } catch {
            return describe(error)
        }
    }

    static func validation(_ source: String) -> String {
        do {
            try PreflightValidator.validate(ScalarText(source))
            return "ok"
        } catch {
            return describe(error)
        }
    }

    private static func describe(_ error: Error) -> String {
        switch error {
        case let error as MermaidSyntaxError:
            return error.message
        case let error as MermaidParseError:
            guard case let .unknownParticipant(_, _, candidates) = error else { return error.description }
            return "\(error) candidates=[\(GraphDump.list(candidates))]"
        case let MermaidError.parse(error):
            return describe(error)
        case MermaidError.internalFailure:
            return "panic"
        case MermaidError.unsupported:
            return "unsupported"
        default:
            return "\(error)"
        }
    }
}
