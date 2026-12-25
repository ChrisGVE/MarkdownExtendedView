// SequenceLimitTests.swift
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

/// Diagrams that are very large, or that no source could give.
final class SequenceLimitTests: XCTestCase {

    private func layout(_ graph: Graph, theme: Theme = .modern) throws -> Layout {
        try SequenceLayoutEngine.layout(of: graph, theme: theme, config: LayoutConfig())
    }

    private func message(_ from: Int, _ to: Int, _ label: String? = nil) -> Edge {
        var edge = RankingFixtures.edge("p\(from)", "p\(to)")
        edge.label = label
        return edge
    }

    /// A diagram with `messages` messages, as many notes and activations, and some frames
    /// that lie in each other. Only a few messages have a label.
    private func largeDiagram(
        participants: Int, messages: Int, labelEvery: Int, frames: Int
    ) -> Graph {
        var graph = Graph()
        graph.kind = .sequence
        graph.sequenceParticipants = (0..<participants).map { "p\($0)" }
        graph.sequenceAutonumber = 1
        for index in 0..<messages {
            let from = index * 7 % participants
            graph.edges.append(message(
                from, index % 5 == 0 ? from : (from + 1 + index % 3) % participants,
                index % labelEvery == 0 ? "a label with some words" : nil
            ))
            graph.sequenceNotes.append(SequenceNote(
                position: [.leftOf, .rightOf, .over][index % 3],
                participants: ["p\(from)", "p0"], label: "note", index: index
            ))
            graph.sequenceActivations.append(SequenceActivation(
                participant: "p\(from % 3)", index: index,
                kind: index % 4 == 3 ? .deactivate : .activate
            ))
        }
        for index in 0..<frames {
            graph.sequenceFrames.append(SequenceFrame(
                kind: .alt,
                sections: [SequenceFrameSection(startIdx: index / 2, endIdx: messages - index / 2)],
                startIdx: index / 2, endIdx: messages - index / 2
            ))
        }
        return graph
    }

    func testThousandsOfParticipants() throws {
        let graph = largeDiagram(participants: 2_000, messages: 150, labelEvery: 30, frames: 150)
        let layout = try layout(graph)
        XCTAssertEqual(layout.nodes.count, 2_000)
        LayoutChecks.assertWellFormed(layout, "wide")
    }

    func testThousandsOfMessages() throws {
        let graph = largeDiagram(participants: 10, messages: 1_000, labelEvery: 40, frames: 100)
        let layout = try layout(graph)
        guard case let .sequence(data) = layout.diagram else { return XCTFail("no sequence") }
        XCTAssertEqual(data.frames.count, 100)
        XCTAssertEqual(data.notes.count, 1_000)
        XCTAssertEqual(data.numbers.last?.value, 1_000)
        LayoutChecks.assertWellFormed(layout, "long")
    }

    /// Bars in bars move to the right, frames in frames keep their place.
    func testDeepNesting() throws {
        var graph = Graph()
        graph.kind = .sequence
        graph.edges = [message(0, 1), message(1, 0, "end")]
        graph.sequenceActivations = Array(
            repeating: SequenceActivation(participant: "p1", index: 0, kind: .activate), count: 3_000
        )
        graph.sequenceFrames = Array(
            repeating: SequenceFrame(
                kind: .loop, sections: [SequenceFrameSection(startIdx: 0, endIdx: 2)],
                startIdx: 0, endIdx: 2
            ),
            count: 1_500
        )
        let layout = try layout(graph)
        guard case let .sequence(data) = layout.diagram else { return XCTFail("no sequence") }
        XCTAssertEqual(data.activations.map(\.depth), Array(0..<3_000))
        XCTAssertEqual(data.frames.count, 1_500)
        LayoutChecks.assertWellFormed(layout, "deep")
    }

    /// Indices outside the diagram and names without a node are harmless.
    func testIndicesOutsideTheDiagram() throws {
        for index in [Int.min, -1, 2, 7, Int.max] {
            for other in [Int.min, -1, 0, 1, Int.max] {
                var graph = Graph()
                graph.kind = .sequence
                graph.edges = [message(0, 1, "one"), message(1, 1, "two")]
                graph.sequenceAutonumber = Int.max
                graph.sequenceParticipants = ["p1", "p1", "listed"]
                for (start, end) in [(index, other), (other, index)] {
                    graph.sequenceFrames.append(SequenceFrame(
                        kind: .par,
                        sections: [
                            SequenceFrameSection(label: "a", startIdx: start, endIdx: end),
                            SequenceFrameSection(label: "b", startIdx: end, endIdx: start),
                        ],
                        startIdx: start, endIdx: end
                    ))
                }
                graph.sequenceNotes = [
                    SequenceNote(position: .over, participants: ["?", "p0"], label: "n", index: index),
                    SequenceNote(position: .leftOf, participants: [], label: "n", index: other),
                ]
                graph.sequenceActivations = [
                    SequenceActivation(participant: "?", index: index, kind: .activate),
                    SequenceActivation(participant: "p1", index: index, kind: .deactivate),
                    SequenceActivation(participant: "p1", index: other, kind: .activate),
                ]
                graph.sequenceBoxes = [SequenceBox(participants: ["?"])]
                LayoutChecks.assertWellFormed(try layout(graph), "\(index) \(other)")
            }
        }
    }

    /// `autonumber 9223372036854775807` with two messages. The Rust renderer counts without a
    /// sign, and its second number is 9223372036854775808.
    func testNumbersPastTheLargestInteger() throws {
        var graph = Graph()
        graph.kind = .sequence
        graph.sequenceAutonumber = Int.max
        graph.edges = [message(0, 1), message(1, 0)]
        guard case let .sequence(data) = try layout(graph).diagram else {
            return XCTFail("no sequence")
        }
        XCTAssertEqual(data.numbers.map(\.value), [Int.max, Int.min])
        XCTAssertEqual(
            data.numbers.map { UInt(bitPattern: $0.value) },
            [9_223_372_036_854_775_807, 9_223_372_036_854_775_808]
        )
    }

    /// No size of the font stops the program, whatever comes of the layout.
    func testUnusualFontSizes() throws {
        let graph = largeDiagram(participants: 3, messages: 6, labelEvery: 2, frames: 6)
        for size in [0, -10, 1e-30, 1e12, 1e30, .greatestFiniteMagnitude, .infinity, .nan] as [Float] {
            var theme = Theme.modern
            theme.fontSize = size
            let layout = try layout(graph, theme: theme)
            XCTAssertEqual(layout.edges.count, 6, "\(size)")
        }
    }

    func testAnEmptyDiagramHasASize() throws {
        var graph = Graph()
        graph.kind = .sequence
        let layout = try layout(graph)
        XCTAssertEqual([layout.width, layout.height], [1, 1])
        XCTAssertEqual(try LayoutInvariants.validateLayoutInvariants(layout), [])
    }

    /// `computeSequenceLayout` needs a graph from `normalizeGraph`.
    func testMissingNodesAreReported() throws {
        var graph = Graph()
        graph.kind = .sequence
        graph.edges = [message(0, 1)]
        XCTAssertThrowsError(try SequenceLayoutEngine.computeSequenceLayout(
            graph, theme: .modern, config: LayoutConfig()
        )) {
            guard case MermaidError.internalFailure = $0 else { return XCTFail("\($0)") }
        }
    }

    // MARK: Cancellation

    func testStopsWhenCancelled() async {
        let graph = largeDiagram(participants: 60, messages: 200, labelEvery: 4, frames: 200)
        let result = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try SequenceLayoutEngine.layout(of: graph, theme: .modern, config: LayoutConfig())
        }.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
    }

    /// The labels take most of the time, and are placed last.
    func testLabelPlacementStopsWhenCancelled() async throws {
        var layout = try SequenceLayoutEngine.computeSequenceLayout(
            SequenceLayoutEngine.normalizeGraph(
                largeDiagram(participants: 4, messages: 60, labelEvery: 1, frames: 60)
            ),
            theme: .modern, config: LayoutConfig()
        )
        layout.edges[0].label = TextBlock(lines: ["x"], width: 10, height: 10)
        let placed = layout
        let share = await ProcessorTime.shareWhenCancelled {
            var layout = placed
            try? SequenceLayoutEngine.resolveSequenceLabelPositions(in: &layout, theme: .modern)
        }
        XCTAssertLessThan(share, 0.2)
    }
}
