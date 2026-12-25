// SequenceRecordingTests.swift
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

/// Compares the parser of sequence diagrams with recorded results of the Rust renderer.
///
/// `Fixtures/Parser/sequence-graphs.json` holds the sequence fixtures, the sources in
/// the unit tests of the Rust renderer, one or more sources for each form of the
/// syntax, many of them malformed, and 120 made at random. The results were written
/// by a program that calls `validate`, `parse_mermaid` and `parse_mermaid_strict` of
/// the Rust renderer.
final class SequenceRecordingTests: XCTestCase {

    private struct Validation: Decodable {
        var name: String
        var source: String
        /// The result of the Rust validator.
        var validate: String
        /// The result without its check for subgraphs, which refuses every `end`.
        var validateWithoutBalance: String
    }

    /// Where the Rust validator refuses the `end` of a block, this one either finds an
    /// `end` too many as well or goes on with the checks after it.
    func testRecordedValidations() throws {
        var acceptedCount = 0
        for recording in try ParserFixtures.decode([Validation].self, "sequence-graphs") {
            let result = ParserOutcome.validation(recording.source)
            let refusal = "expected matching subgraph"
            if !recording.validate.hasSuffix(refusal) {
                XCTAssertEqual(result, recording.validate, recording.name)
            } else if !result.hasSuffix(refusal) {
                XCTAssertEqual(result, recording.validateWithoutBalance, recording.name)
                acceptedCount += 1
            }
        }
        XCTAssertGreaterThan(acceptedCount, 40)
    }

    func testFixturesPassTheValidator() throws {
        for (name, source) in try ParserFixtures.sources() where name.hasPrefix("sequence/") {
            XCTAssertEqual(ParserOutcome.validation(source), "ok", name)
        }
    }

    func testRecordedGraphs() throws {
        let recordings = try ParserFixtures.recordings("sequence-graphs")
        XCTAssertGreaterThan(recordings.count, 240)
        XCTAssertEqual(recordings.filter { $0.name.hasPrefix("fixture ") }.count, 3)
        for recording in recordings {
            let source = ScalarText(recording.source)
            XCTAssertEqual(DiagramKindDetector.kind(of: source), .sequence, recording.name)
            do {
                let diagram = try SequenceParser.parse(source)
                XCTAssertEqual(recording.parse, "ok", recording.name)
                XCTAssertEqual(GraphDump.linesWithSequence(diagram), recording.graph, recording.name)
            } catch let error as MermaidSyntaxError {
                XCTAssertEqual(error.message, recording.parse, recording.name)
            }
        }
    }
}

extension GraphDump {
    /// The lines of `diagram`, followed by those of the fields that only a sequence
    /// diagram has.
    static func linesWithSequence(_ diagram: ParsedDiagram) -> [String] {
        var rest = diagram
        rest.graph.sequenceParticipants = []
        rest.graph.sequenceAutonumber = nil
        rest.graph.sequenceFrames = []
        rest.graph.sequenceNotes = []
        rest.graph.sequenceActivations = []
        rest.graph.sequenceBoxes = []

        let graph = diagram.graph
        var lines = self.lines(rest)
        lines.append("participants [\(list(graph.sequenceParticipants))]")
        lines.append("autonumber \(graph.sequenceAutonumber.map(String.init) ?? "-")")
        lines += graph.sequenceFrames.map { frame in
            let sections = frame.sections.map { "\($0.startIdx)..\($0.endIdx) \(quoted($0.label))" }
            return "frame \(capitalised(frame.kind)) \(frame.startIdx)..\(frame.endIdx) "
                + "sections=[\(sections.joined(separator: ", "))]"
        }
        lines += graph.sequenceNotes.map { note in
            "note \(capitalised(note.position)) \(note.index) [\(list(note.participants))] "
                + "label=\(quoted(note.label))"
        }
        lines += graph.sequenceActivations.map { activation in
            "activation \(capitalised(activation.kind)) \(activation.index) \(quoted(activation.participant))"
        }
        lines += graph.sequenceBoxes.map { box in
            "box color=\(quoted(box.color)) label=\(quoted(box.label)) [\(list(box.participants))]"
        }
        return lines
    }

    /// The name of an enumeration case as the Rust renderer writes it.
    private static func capitalised<Value>(_ value: Value) -> String {
        let name = String(describing: value)
        return name.prefix(1).uppercased() + name.dropFirst()
    }
}
