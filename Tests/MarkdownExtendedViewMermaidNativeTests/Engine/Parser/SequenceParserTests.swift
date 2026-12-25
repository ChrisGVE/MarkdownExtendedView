// SequenceParserTests.swift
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

/// The sequence tests of the Rust renderer's parser, with their expected values, and
/// the rules that are easy to break.
final class SequenceParserTests: XCTestCase {

    private func graph(_ statements: String) throws -> Graph {
        try SequenceParser.parse(ScalarText("sequenceDiagram\n\(statements)")).graph
    }

    // MARK: Tests of the Rust renderer

    func testBasicDiagram() throws {
        let graph = try graph("participant A as Alice\nparticipant Bob\nA->>Bob: Hello\nBob-->>A: Hi")
        XCTAssertEqual(graph.kind, .sequence)
        XCTAssertEqual(graph.sequenceParticipants, ["A", "Bob"])
        XCTAssertEqual(graph.nodes["A"]?.label, "Alice")
        XCTAssertEqual(graph.edges, [
            Edge(from: "A", to: "Bob", label: "Hello", directed: true, arrowStart: false, arrowEnd: true, style: .solid),
            Edge(from: "Bob", to: "A", label: "Hi", directed: true, arrowStart: false, arrowEnd: true, style: .dotted),
        ])
    }

    func testDatabaseParticipant() throws {
        XCTAssertEqual(try graph("database DB\nDB->>DB: ping").nodes["DB"]?.shape, .cylinder)
    }

    func testAutonumberOff() throws {
        XCTAssertNil(try graph("autonumber off\nA->>B: ping").sequenceAutonumber)
    }

    func testAltSections() throws {
        let graph = try graph("A->>B: req\nalt ok\nB-->>A: yes\nelse bad\nB-->>A: no\nend")
        XCTAssertEqual(graph.kind, .sequence)
        XCTAssertEqual(graph.edges.count, 3)
        XCTAssertEqual(graph.sequenceFrames, [SequenceFrame(kind: .alt, sections: [
            SequenceFrameSection(label: "ok", startIdx: 1, endIdx: 2),
            SequenceFrameSection(label: "bad", startIdx: 2, endIdx: 3),
        ], startIdx: 1, endIdx: 3)])
    }

    func testParSections() throws {
        let frames = try graph("A->>B: req\npar first\nB-->>A: yes\nand second\nB-->>A: no\nend").sequenceFrames
        XCTAssertEqual(frames.map(\.kind), [.par])
        XCTAssertEqual(frames.first?.sections.map(\.label), ["first", "second"])
    }

    func testCriticalSections() throws {
        let frames = try graph("A->>B: req\ncritical ok\nB-->>A: yes\noption fail\nB-->>A: no\nend").sequenceFrames
        XCTAssertEqual(frames.map(\.kind), [.critical])
        XCTAssertEqual(frames.first?.sections.map(\.label), ["ok", "fail"])
    }

    func testBox() throws {
        XCTAssertEqual(
            try graph("box Aqua Group\nparticipant A\nparticipant B\nend").sequenceBoxes,
            [SequenceBox(label: "Group", color: "Aqua", participants: ["A", "B"])]
        )
    }

    func testNotes() throws {
        let graph = try graph("""
            participant Alice
            participant Bob
            Alice->>Bob: Hello
            Note over Alice,Bob: ping
            Bob-->>Alice: Hi
            Note right of Bob: done
            """)
        XCTAssertEqual(graph.sequenceNotes, [
            SequenceNote(position: .over, participants: ["Alice", "Bob"], label: "ping", index: 1),
            SequenceNote(position: .rightOf, participants: ["Bob"], label: "done", index: 2),
        ])
    }

    // MARK: Rules easy to break

    func testParticipantsKeepTheOrderOfTheirFirstMention() throws {
        let graph = try graph("C->>A: x\nNote over B: y\nactivate D\nparticipant A as Late\nA<-E: z")
        XCTAssertEqual(graph.sequenceParticipants, ["C", "A", "B", "D", "E"])
        XCTAssertEqual(graph.nodeOrder, ["C": 0, "A": 1, "B": 2, "D": 3, "E": 4])
        XCTAssertEqual(graph.nodes.map(\.value.label), ["Late", "B", "C", "D", "E"])
    }

    /// The bar starts or ends at the message itself, whose index is also that of an
    /// `activate` line just before it.
    func testActivations() throws {
        XCTAssertEqual(
            try graph("A->>+B: x\nactivate A\nB-->>-A: y\ndeactivate B").sequenceActivations,
            [
                SequenceActivation(participant: "B", index: 0, kind: .activate),
                SequenceActivation(participant: "A", index: 1, kind: .activate),
                SequenceActivation(participant: "A", index: 1, kind: .deactivate),
                SequenceActivation(participant: "B", index: 2, kind: .deactivate),
            ]
        )
    }

    /// A frame closes before a box, and what is never closed ends with the source.
    func testBlocksCloseFromTheInside() throws {
        let graph = try graph("box red one\nloop a\nopt b\nA->>B: x\nend\nA->>B: y")
        XCTAssertEqual(graph.sequenceFrames.map(\.kind), [.opt, .loop])
        XCTAssertEqual(graph.sequenceFrames.map(\.endIdx), [1, 2])
        XCTAssertEqual(graph.sequenceFrames.map { $0.sections.map(\.endIdx) }, [[1], [2]])
        XCTAssertEqual(graph.sequenceBoxes, [SequenceBox(label: "one", color: "red", participants: [])])
    }
}
