// SequenceSVGTests.swift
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

/// Details of the drawing of sequence diagrams that the recorded diagrams do not reach.
final class SequenceSVGTests: XCTestCase {
    private func layout(
        nodes: [NodeLayout] = [], messages: [EdgeLayout] = [], change: (inout SequenceData) -> Void = { _ in }
    ) -> Layout {
        var data = SequenceData(
            lifelines: [], footboxes: [], boxes: [], frames: [], notes: [], activations: [], numbers: []
        )
        change(&data)
        var map = SortedMap<String, NodeLayout>()
        for node in nodes { map[node.id] = node }
        return Layout(
            kind: .sequence, nodes: map, edges: messages, subgraphs: [], width: 200, height: 100,
            diagram: .sequence(data)
        )
    }

    private func render(_ layout: Layout) throws -> String {
        try SequenceSVG.render(layout, theme: .modern, config: LayoutConfig())
    }

    /// A message along the x axis with a label above it.
    private static func message(_ lines: [String] = ["go"]) -> EdgeLayout {
        var message = RenderFixtures.edge(stroke: nil)
        message.points = [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 120, y: 0)]
        message.label = TextBlock(lines: lines, width: 20, height: 24)
        return message
    }

    // MARK: - Cases from the tests of the Rust renderer

    private static let route = [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 120, y: 0)]

    private func isVisible(
        _ rect: LayoutRect, _ position: SVGLabelBackground.Position, in kind: DiagramKind
    ) -> Bool {
        SVGLabelBackground.isVisible(rect, for: position, along: Self.route, in: kind)
    }

    func testCentreLabelCloseToItsMessageHasABackground() {
        let near = LayoutRect(x: 40, y: -11.5, width: 24, height: 10)
        XCTAssertTrue(isVisible(near, .center, in: .sequence))
        XCTAssertFalse(isVisible(near, .center, in: .flowchart))
    }

    func testEndLabelWithASmallGapHasABackground() {
        let near = LayoutRect(x: 8, y: -8.9, width: 16, height: 8)
        XCTAssertTrue(isVisible(near, .start, in: .sequence))
        XCTAssertFalse(isVisible(near, .start, in: .class))
    }

    func testEndLabelOnItsMessageHasABackground() {
        let touching = LayoutRect(x: 8, y: -4, width: 16, height: 8)
        XCTAssertTrue(isVisible(touching, .start, in: .sequence))
        XCTAssertFalse(isVisible(touching, .start, in: .class))
    }

    // MARK: - Messages

    func testBackgroundDependsOnTheGap() throws {
        let background = "<rect class=\"edgeLabel sequenceEdgeLabel\""
        var message = Self.message()
        XCTAssertFalse(try render(layout(messages: [message])).contains(background))
        // 12 for half of the label, 2 for its padding, and a gap of 2.
        message.labelAnchor = LayoutPoint(x: 60, y: -16)
        XCTAssertTrue(try render(layout(messages: [message])).contains(background))
    }

    /// The Rust renderer writes such a width as it is, and a browser then ignores it.
    func testWidthsThatAreNoneCountAsUnset() throws {
        let plain = try render(layout(messages: [Self.message()]))
        XCTAssertTrue(plain.contains("stroke-width=\"1.5\""))
        for width in [Float.infinity, -.infinity, .nan, -1] {
            var message = Self.message()
            message.overrideStyle.strokeWidth = width
            XCTAssertEqual(try render(layout(messages: [message])), plain, "\(width)")
        }
    }

    /// The numbers that the Rust renderer shows after `autonumber 9223372036854775807`.
    func testNumbersGoOnPastTheLargestInt() throws {
        let numbers = [Int.max, .min].map { SequenceNumberLayout(x: 0, y: 0, value: $0) }
        let svg = try render(layout { $0.numbers = numbers })
        XCTAssertTrue(svg.contains(">9223372036854775807</text>"), svg)
        XCTAssertTrue(svg.contains(">9223372036854775808</text>"), svg)
    }

    // MARK: - Failures

    func testOtherKindsAreRefused() {
        let empty = layout()
        var wrongKind = empty
        wrongKind.kind = .state
        var wrongContent = empty
        wrongContent.diagram = .graph(stateNotes: [])
        for layout in [wrongKind, wrongContent] {
            XCTAssertThrowsError(try render(layout)) { error in
                XCTAssertEqual(error as? MermaidError, .unsupported(layout.kind))
            }
        }
        XCTAssertNoThrow(try render(empty))
    }

    func testNumbersThatAreNotFiniteFail() {
        let broken = layout { $0.numbers = [SequenceNumberLayout(x: .nan, y: 0, value: 1)] }
        XCTAssertThrowsError(try render(broken)) { error in
            guard case .internalFailure = error as? MermaidError else { return XCTFail("\(error)") }
        }
    }

    // MARK: - Cancellation

    private static let count = 1_500
    private static let longText = TextBlock(
        lines: (0..<count).map { "line \($0)" }, width: 100, height: 90_000
    )

    private static func participant(_ label: TextBlock) -> NodeLayout {
        NodeLayout(
            id: "A", x: 0, y: 0, width: 200, height: 50, label: label, shape: .actorBox, style: NodeStyle(),
            hidden: false
        )
    }

    private static func note(_ label: TextBlock) -> SequenceNoteLayout {
        SequenceNoteLayout(
            x: 0, y: 0, width: 100, height: 40, label: label, position: .over, participants: ["A"], index: 0
        )
    }

    private static func frame(_ label: TextBlock, sections: Int) -> SequenceFrameLayout {
        let section = SequenceLabel(x: 0, y: 0, text: TextBlock(lines: ["[x]"], width: 10, height: 20))
        return SequenceFrameLayout(
            kind: .alt, x: 0, y: 0, width: 100, height: 100,
            labelBox: LayoutRect(x: 0, y: 0, width: 40, height: 20), label: SequenceLabel(x: 0, y: 0, text: label),
            sectionLabels: Array(repeating: section, count: sections), dividers: Array(repeating: 1, count: sections)
        )
    }

    /// One element can hold most of a diagram, so its lines are not drawn to the end when
    /// nobody waits for the picture any more.
    func testDrawingOfAnElementStopsWhenCancelled() async {
        let short = TextBlock(lines: ["x"], width: 10, height: 20)
        let elements: [(String, @Sendable (SequenceSVGWriter) -> SVGMarkup)] = [
            ("participant", { $0.participant(Self.participant(Self.longText)) }),
            ("note", { $0.note(Self.note(Self.longText)) }),
            ("message", { $0.message(Self.message(Self.longText.lines), index: 0) }),
            ("frame label", { $0.frame(Self.frame(Self.longText, sections: 0)) }),
            ("frame sections", { $0.frame(Self.frame(short, sections: Self.count)) }),
            ("box", {
                $0.box(SequenceBoxLayout(x: 0, y: 0, width: 9, height: 9, label: Self.longText, color: nil))
            }),
        ]
        for (name, draw) in elements {
            let share = await ProcessorTime.shareWhenCancelled {
                _ = draw(SequenceSVGWriter(theme: .modern, config: LayoutConfig()))
            }
            XCTAssertLessThan(share, 0.3, name)
        }
    }

    /// A diagram can have thousands of elements of each sort.
    func testDrawingOfManyElementsStopsWhenCancelled() async {
        let short = TextBlock(lines: ["x"], width: 10, height: 20)
        let notes = layout { $0.notes = Array(repeating: Self.note(short), count: Self.count) }
        let numbers = layout {
            $0.numbers = (0..<Self.count).map { SequenceNumberLayout(x: 0, y: 0, value: $0) }
        }
        let messages = layout(messages: Array(repeating: Self.message(), count: Self.count))
        for layout in [notes, numbers, messages] {
            let share = await ProcessorTime.shareWhenCancelled {
                _ = try? SequenceSVG.render(layout, theme: .modern, config: LayoutConfig())
            }
            XCTAssertLessThan(share, 0.3)
        }
    }

    /// A picture that lacks the lines not drawn any more must not be handed out.
    func testInterruptedDrawingIsNoPicture() async {
        let layouts = [
            layout(), layout(nodes: [Self.participant(Self.longText)]),
            layout { $0.footboxes = [Self.participant(Self.longText)] },
        ]
        for layout in layouts {
            let task = Task { () -> String in
                withUnsafeCurrentTask { $0?.cancel() }
                return try SequenceSVG.render(layout, theme: .modern, config: LayoutConfig())
            }
            switch await task.result {
            case .success: XCTFail("the document was written")
            case let .failure(error): XCTAssertTrue(error is CancellationError, "\(error)")
            }
        }
    }
}
