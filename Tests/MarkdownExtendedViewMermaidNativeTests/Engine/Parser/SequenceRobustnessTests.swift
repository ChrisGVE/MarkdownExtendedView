// SequenceRobustnessTests.swift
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

/// Feeds long, deeply nested and damaged sources to the parser of sequence diagrams.
final class SequenceRobustnessTests: XCTestCase {

    /// A source of `length` bytes: `unit` repeated between `head` and `tail`. A `#`
    /// in the head stands for a name that takes half of the length.
    private struct Shape {
        var head: String
        var unit: String
        var tail = ""

        func source(length: Int) -> ScalarText {
            let name = String(repeating: "n", count: head.contains("#") ? length / 2 : 0)
            let start = "sequenceDiagram\n" + head.replacingOccurrences(of: "#", with: name)
            let room = length - start.utf8.count - tail.utf8.count
            return ScalarText(start + String(repeating: unit, count: room / unit.utf8.count) + tail)
        }
    }

    private static let shapes = [
        // Many lines.
        Shape(head: "", unit: "A->>B:x\n"), Shape(head: "", unit: "loop x\n"), Shape(head: "", unit: "end\n"),
        Shape(head: "", unit: "loop\nend\n"), Shape(head: "alt\n", unit: "else x\n"), Shape(head: "", unit: "box\n"),
        Shape(head: "box\n", unit: "actor A\n"), Shape(head: "", unit: "Note over A:x\n"),
        Shape(head: "", unit: "activate A\n"), Shape(head: "", unit: "autonumber\n"), Shape(head: "", unit: "x\n"),
        Shape(head: "participant A as #\n", unit: "A->>A:x\n"), Shape(head: "actor #\n", unit: "A->>A:x\n"),
        // One long line.
        Shape(head: "A", unit: "->>", tail: "B"), Shape(head: "A", unit: "-", tail: "B"),
        Shape(head: "", unit: "->"), Shape(head: "A->>B:", unit: "x"), Shape(head: "A", unit: " ", tail: "->>B"),
        Shape(head: "Note over A", unit: ",A", tail: ":x"), Shape(head: "Note over A", unit: ":"),
        Shape(head: "participant A", unit: " as "), Shape(head: "participant ", unit: "\""),
        Shape(head: "box ", unit: "a "), Shape(head: "box ", unit: "\\\""), Shape(head: "autonumber ", unit: "9"),
        Shape(head: "autonumber ", unit: "1 "), Shape(head: "loop ", unit: "loop "),
    ]

    /// Each shape is parsed at two lengths, one four times the other: linear time
    /// grows by 4 and quadratic time by 16.
    func testLongSourcesAreParsedInLinearTime() {
        let long = MermaidRenderGuard.maxSourceBytes / 16
        DispatchQueue.concurrentPerform(iterations: Self.shapes.count) { index in
            let sources = [long / 4, long].map(Self.shapes[index].source)
            // A disturbed measurement gets two more chances; quadratic time fails all.
            let isLinear = (0..<3).contains { _ in
                let times = sources.map { source in
                    ProcessorTime.seconds { _ = try? SequenceParser.parse(source) }
                }
                return times[1] < times[0] * 8 + 0.005
            }
            XCTAssertTrue(isLinear, "\(Self.shapes[index])")
        }
    }

    /// The names differ, unlike in the shapes above.
    func testManyParticipantsInABox() throws {
        let declarations = (0..<4_000).map { "participant p\($0)\n" }.joined()
        let graph = try SequenceParser.parse(ScalarText("sequenceDiagram\nbox\n\(declarations)end")).graph
        XCTAssertEqual(graph.sequenceBoxes.first?.participants.count, 4_000)
        XCTAssertEqual(graph.sequenceParticipants.last, "p3999")
    }

    func testDeepNesting() throws {
        let depth = 5_000
        let opening = String(repeating: "loop x\n", count: depth)
        for closing in ["", String(repeating: "end\n", count: depth)] {
            let source = ScalarText("sequenceDiagram\n\(opening)A->>B: hi\n\(closing)")
            let frames = try SequenceParser.parse(source).graph.sequenceFrames
            XCTAssertEqual(frames.count, depth)
            XCTAssertTrue(frames.allSatisfy { $0.startIdx == 0 && $0.endIdx == 1 })
        }
    }

    /// Cut the fixtures at many places, and put odd text there.
    func testDamagedFixturesNeverCrash() throws {
        let sources = try ParserFixtures.sources().filter { $0.key.hasPrefix("sequence/") }
        XCTAssertEqual(sources.count, 3)
        let insertions = ["", "\n", "->>", ":", "\"", "%%", " as ", "end\n", "\u{0}"].map { ScalarText($0) }
        for (name, source) in sources {
            let text = ScalarText(source)
            for (number, cut) in stride(from: text.startIndex, to: text.endIndex, by: 4).enumerated() {
                let damaged = text[..<cut] + insertions[number % insertions.count] + text[cut...].dropFirst(3)
                XCTAssertNoThrow(try SequenceParser.parse(damaged), "\(name) \(cut)")
            }
        }
    }

    func testCancelledTaskStopsTheParser() async {
        let result = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try SequenceParser.parse(ScalarText("sequenceDiagram\nA->>B: x"))
        }.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
    }
}
