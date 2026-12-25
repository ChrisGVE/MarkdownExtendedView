// SequenceLayoutTests.swift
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

/// Compares complete layouts of sequence diagrams with those of the Rust renderer, exactly.
final class SequenceLayoutTests: XCTestCase {

    func testFixturesMatchRust() throws {
        let fixtures = try SequenceRecordings.load().filter(\.isFixture)
        XCTAssertEqual(fixtures.count, 6)
        for recording in fixtures { try assertMatchesRust(recording) }
    }

    /// The generated diagrams have everything that a sequence diagram can have.
    func testRecordingsCoverEveryPart() throws {
        let recordings = try SequenceRecordings.load()
        let graphs = try recordings.map { try $0.graph.graph() }
        let frames = graphs.flatMap(\.sequenceFrames)
        for kind in SequenceFrameKind.all {
            XCTAssertTrue(frames.contains { $0.kind == kind }, "\(kind)")
        }
        let notes = graphs.flatMap(\.sequenceNotes)
        for position in [SequenceNotePosition.leftOf, .rightOf, .over] {
            XCTAssertTrue(notes.contains { $0.position == position }, "\(position)")
        }
        XCTAssertTrue(notes.contains { $0.participants.count > 1 })
        let parts: [(String, (Graph) -> Bool)] = [
            ("nested frame", { graph in
                graph.sequenceFrames.contains { outer in
                    graph.sequenceFrames.contains {
                        $0.startIdx > outer.startIdx && $0.endIdx <= outer.endIdx
                    }
                }
            }),
            ("frame with sections", { $0.sequenceFrames.contains { $0.sections.count > 2 } }),
            ("activation", { !$0.sequenceActivations.isEmpty }),
            ("box", { $0.sequenceBoxes.contains { !$0.participants.isEmpty } }),
            ("numbers", { $0.sequenceAutonumber != nil && !$0.edges.isEmpty }),
            ("message to itself", { $0.edges.contains { $0.from == $0.to } }),
            ("label with lines", { $0.edges.contains { $0.label?.contains("<br/>") == true } }),
            ("labels at the ends", {
                $0.edges.contains { $0.startLabel != nil && $0.endLabel != nil }
            }),
            ("participant without a node", { graph in
                graph.sequenceParticipants.contains { !graph.nodes.contains($0) }
            }),
            ("node that is not listed", { $0.nodes.count > $0.sequenceParticipants.count }),
            ("no message", { $0.edges.isEmpty }),
        ]
        for (part, isIn) in parts {
            XCTAssertGreaterThanOrEqual(graphs.filter(isIn).count, 3, part)
        }
        XCTAssertGreaterThanOrEqual(Set(recordings.map(\.renderTheme.fontSize)).count, 8)
        XCTAssertEqual(Set(recordings.map(\.theme)), [nil, "mermaidDefault"])
    }
}

/// The comparison of the generated diagrams. It is in two classes, which can run at the
/// same time.
final class EvenSequenceLayoutTests: XCTestCase {
    func testGeneratedDiagramsMatchRust() throws {
        let generated = try SequenceRecordings.load().filter { !$0.isFixture }
        XCTAssertGreaterThanOrEqual(generated.count, 200)
        for index in stride(from: 0, to: generated.count, by: 2) {
            try assertMatchesRust(generated[index])
        }
    }
}

final class OddSequenceLayoutTests: XCTestCase {
    func testGeneratedDiagramsMatchRust() throws {
        let generated = try SequenceRecordings.load().filter { !$0.isFixture }
        for index in stride(from: 1, to: generated.count, by: 2) {
            try assertMatchesRust(generated[index])
        }
    }
}

private extension RecordedSequence {
    var isFixture: Bool { name.hasPrefix("sequence/") }
}

private extension XCTestCase {

    /// Compare part by part, so that a failure names the first part that differs.
    func assertMatchesRust(_ recording: RecordedSequence) throws {
        let name = recording.name
        let layout = try recording.computedLayout()
        let expected = try recording.layout.layout()
        if layout == expected { return }
        for (part, other) in zip(parts(of: layout), parts(of: expected)) where part != other {
            return XCTFail("\(name):\n\(part)\nbut Rust has\n\(other)")
        }
        XCTFail("\(name): the number of parts differs")
    }

    func parts(of layout: Layout) -> [String] {
        guard case let .sequence(data) = layout.diagram else { return ["\(layout.diagram)"] }
        return layout.nodes.values.map { "\($0)" } + layout.edges.map { "\($0)" }
            + data.lifelines.map { "\($0)" } + data.footboxes.map { "\($0)" }
            + data.boxes.map { "\($0)" } + data.frames.map { "\($0)" }
            + data.notes.map { "\($0)" } + data.activations.map { "\($0)" }
            + data.numbers.map { "\($0)" }
            + ["\(layout.kind) \(layout.width) \(layout.height) \(layout.subgraphs)"]
    }
}
