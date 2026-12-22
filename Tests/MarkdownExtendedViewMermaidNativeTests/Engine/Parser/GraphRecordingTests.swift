// GraphRecordingTests.swift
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

/// Compares the parsers of class, state and entity-relationship diagrams with
/// recorded results of the Rust renderer.
///
/// `Fixtures/Parser/<kind>-graphs.json` holds the fixtures of the kind, the sources
/// in the unit tests of the Rust renderer, one or more sources for each form of the
/// syntax, many of them malformed, and some made at random. The results were
/// written by a program that calls `validate`, `parse_mermaid` and
/// `parse_mermaid_strict` of the Rust renderer.
final class GraphRecordingTests: XCTestCase {

    func testClassGraphs() throws {
        try assertRecordedResults("class-graphs", kind: .class, fixtures: 2, atLeast: 120)
    }

    func testStateGraphs() throws {
        try assertRecordedResults("state-graphs", kind: .state, fixtures: 2, atLeast: 130)
    }

    func testERGraphs() throws {
        try assertRecordedResults("er-graphs", kind: .er, fixtures: 1, atLeast: 80)
    }

    private func assertRecordedResults(
        _ file: String, kind: DiagramKind, fixtures: Int, atLeast count: Int
    ) throws {
        let recordings = try ParserFixtures.recordings(file)
        XCTAssertGreaterThanOrEqual(recordings.count, count)
        XCTAssertEqual(recordings.filter { $0.name.hasPrefix("fixture ") }.count, fixtures)
        for recording in recordings {
            let source = recording.source
            let detected = DiagramKindDetector.kind(of: ScalarText(source))
            XCTAssertTrue(detected == kind || detected == nil, recording.name)

            let result = ParserOutcome.unchecked(source).result
            XCTAssertEqual(result, recording.parse, recording.name)
            let diagram = try? MermaidParser.parseUnchecked(ScalarText(source))
            XCTAssertEqual(diagram.map(GraphDump.linesWithNotes) ?? [], recording.graph, recording.name)

            XCTAssertEqual(ParserOutcome.validation(source), recording.validate, recording.name)
            // The Rust renderer reports a source without a header as a mistake, this
            // one as an unsupported kind.
            let expected = detected == nil ? "unsupported" : recording.strict
            XCTAssertEqual(ParserOutcome.checked(source), expected, recording.name)
        }
    }
}

extension GraphDump {
    /// The lines of `diagram`, with one more for each state note at the end.
    static func linesWithNotes(_ diagram: ParsedDiagram) -> [String] {
        var withoutNotes = diagram
        withoutNotes.graph.stateNotes = []
        return lines(withoutNotes) + diagram.graph.stateNotes.map { note in
            let position = note.position == .leftOf ? "LeftOf" : "RightOf"
            return "stateNote \(position) \(quoted(note.target)) label=\(quoted(note.label))"
        }
    }
}
