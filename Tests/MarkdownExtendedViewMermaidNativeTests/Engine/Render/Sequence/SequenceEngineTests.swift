// SequenceEngineTests.swift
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

/// Compares the documents made of the sources with those of the Rust renderer.
final class SequenceDocumentTests: XCTestCase {

    private let modern = MermaidConfig(theme: .modern)

    func testDocumentsMatchRust() throws {
        let documents = try SequenceDocument.all()
        XCTAssertGreaterThan(documents.count, 80)
        var acceptedCount = 0
        for document in documents {
            let name = document.name
            let (layout, svg) = try draw(document.source, with: modern)
            let actual = try DrawnElement.elements(of: svg, layout: layout)
            let expected = try DrawnElement.elements(of: document.svg, layout: layout)
            XCTAssertEqual(actual.count, expected.count, name)
            if let (element, other) = zip(actual, expected).first(where: { $0 != $1 }) {
                XCTFail("\(name):\n\(element)\nbut Rust draws\n\(other)")
            }
            XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, "\(name) is changed before it is shown")
            if try assertEngineDraws(document.source, as: svg, with: modern) { acceptedCount += 1 }
        }
        XCTAssertGreaterThan(acceptedCount, 40)
    }

    /// The programs that recorded the results read each source without checking it for mistakes,
    /// and did not apply the settings in it.
    private func draw(_ source: String, with config: MermaidConfig) throws -> (Layout, String) {
        let graph = try MermaidParser.parseUnchecked(ScalarText(source)).graph
        let layout = try LayoutEngine.computeLayout(graph: graph, theme: config.theme, config: config.layout)
        return (layout, try SequenceSVG.render(layout, theme: config.theme, config: config.layout))
    }

    /// The engine gives `svg` for `source`, unless it refuses the source for a mistake or the
    /// source has settings.
    ///
    /// - Returns: Whether the two were compared.
    private func assertEngineDraws(
        _ source: String, as svg: String, with config: MermaidConfig
    ) throws -> Bool {
        guard let diagram = try? MermaidParser.parse(source), diagram.settings == nil else { return false }
        let drawn = try MermaidEngine.renderSVG(source, config: config)
        XCTAssertTrue(drawn == svg, source)
        return true
    }

    /// `SequenceSVGRecordingTests` compares the documents made of the recorded layouts with
    /// those of the Rust renderer.
    func testDiagramsAreDrawnFromTheLayoutsOfRust() throws {
        let fixtures = try ParserFixtures.sources()
        for recording in try SequenceSVGRecording.all(.fixtures) {
            try assertDrawn(try XCTUnwrap(fixtures["sequence/\(recording.name)"], recording.name), recording)
        }
        let generated = try SequenceDocument.generatedSources()
        let recordings = try SequenceSVGRecording.all(.generated)
        XCTAssertEqual(recordings.count, 100)
        for recording in recordings {
            try assertDrawn(try XCTUnwrap(generated[recording.name], recording.name), recording)
        }
    }

    private func assertDrawn(_ source: String, _ recording: SequenceSVGRecording) throws {
        let config = MermaidConfig(theme: recording.theme)
        let (drawn, svg) = try draw(source, with: config)
        var layout = recording.layout
        guard case let .sequence(drawnData) = drawn.diagram, case var .sequence(data) = layout.diagram
        else { return XCTFail(recording.name) }
        // Rust draws the bars that a source leaves open in a random order.
        let bars = [drawnData.activations, data.activations].map { $0.map { "\($0)" }.sorted() }
        XCTAssertEqual(bars[0], bars[1], recording.name)
        data.activations = drawnData.activations
        layout.diagram = .sequence(data)
        let expected = try SequenceSVG.render(layout, theme: config.theme, config: config.layout)
        XCTAssertTrue(svg == expected, recording.name)
        _ = try assertEngineDraws(source, as: svg, with: config)
    }
}

/// Sequence diagrams on the whole way from the source to the document.
final class SequenceEngineTests: XCTestCase {

    private let modern = MermaidConfig(theme: .modern)

    // MARK: - Settings and display

    private let greeting = "sequenceDiagram\nAlice->>Bob: Hello\nBob-->>Alice: Hi"

    func testDirectiveChangesTheSettings() throws {
        let directive = """
            %%{init: {"themeVariables": {"actorBkg": "#123456", "noteBkg": "#654321", "fontSize": 20}, \
            "preferredAspectRatio": 2}}%%

            """
        let source = greeting + "\nNote over Bob: done"
        var expected = modern
        expected.theme.sequenceActorFill = "#123456"
        expected.theme.sequenceNoteFill = "#654321"
        expected.theme.fontSize = 20
        expected.layout.preferredAspectRatio = 2
        let svg = try MermaidEngine.renderSVG(directive + source, config: modern)
        XCTAssertEqual(svg, try MermaidEngine.renderSVG(source, config: expected))
        XCTAssertNotEqual(svg, try MermaidEngine.renderSVG(source, config: modern))
    }

    /// The background and the lines have the colours of the view, and the size includes the
    /// margin of 50 at the sides, 10 above and 11 below.
    func testColoursAndSizeReachTheView() throws {
        let options = MermaidRenderOptions(
            colorOverrideMask: [.background, .foreground, .accent], backgroundRGBA: 0x1122_33FF,
            foregroundRGBA: 0x4455_66FF, accentRGBA: 0x7788_99FF
        )
        let result = SwiftRenderBackend().render(code: greeting, format: .vectorSVG, options: options)
        guard case let .success(.svg(svg), size) = result else { return XCTFail("\(result)") }
        for color in ["#112233", "#445566"] { XCTAssertTrue(svg.contains(color), color) }
        let layout = try LayoutEngine.computeLayout(
            graph: MermaidParser.parse(greeting).graph, theme: .modern, config: LayoutConfig()
        )
        XCTAssertEqual(size.width, CGFloat(layout.width + 100), accuracy: 0.001)
        XCTAssertEqual(size.height, CGFloat(layout.height + 21), accuracy: 0.001)
        let document = try XCTUnwrap(SVGDisplayDocument(svg: svg))
        XCTAssertEqual(try XCTUnwrap(document.aspectRatio), size.width / size.height, accuracy: 0.001)
    }

    // MARK: - Failures

    func testPartsAreCounted() throws {
        XCTAssertNoThrow(try MermaidEngine.renderSVG(greeting, config: modern, maxNodes: 4))
        let sources = [
            greeting + "\nNote over Bob: x",
            "sequenceDiagram\nalt a\n" + String(repeating: "else\n", count: 5_000) + "end",
            "sequenceDiagram\n" + String(repeating: "box\nend\n", count: 5_001),
            "sequenceDiagram\n" + String(repeating: "A->>B: x\n", count: 5_000),
        ]
        for (source, limit) in zip(sources, [4, nil, nil, nil]) {
            XCTAssertThrowsError(try MermaidEngine.renderSVG(source, config: modern, maxNodes: limit)) {
                XCTAssertEqual($0 as? MermaidError, .tooLarge, String(source.prefix(30)))
            }
        }
    }

    /// Numbers past the largest integer and texts of any length give a picture.
    func testUnusualSourcesAreDrawn() throws {
        let word = String(repeating: "W", count: 100_000)
        for source in [
            "sequenceDiagram", "sequenceDiagram\nautonumber 9223372036854775807\nA->>B: x\nB->>A: y",
            "sequenceDiagram\nparticipant A as \(word)\nA->>A: \(word)",
            "sequenceDiagram\nNote over A: \(word)\nloop \(word)\nend",
        ] {
            let svg = try MermaidEngine.renderSVG(source, config: modern)
            XCTAssertNotNil(SVGDisplayDocument(svg: svg), String(source.prefix(40)))
        }
    }

    /// Long labels in nested frames take the longest of all sources of this length.
    func testLongestDiagramStopsWhenCancelled() async {
        let result = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return SwiftRenderBackend().render(
                code: Self.slowSource(messages: 2_400), format: .vectorSVG, options: MermaidRenderOptions()
            )
        }.value
        guard case .renderError("render cancelled") = result else { return XCTFail("\(result)") }
    }

    /// Two frames open before each of the first messages and close after one of the last, as
    /// many as the limit on the number of elements leaves room for. Each label is one long word.
    static func slowSource(messages: Int) -> String {
        let pairs = (WorkUnits.limit(for: .sequence) - 4 - messages) / 4
        var lines = ["sequenceDiagram"] + (0..<4).map { "participant p\($0)" }
        for index in 0..<messages {
            if index < pairs { lines += ["alt if", "alt if"] }
            let from = index * 7 % 4
            lines.append("p\(from)->>p\((from + 1 + index % 3) % 4): " + String(repeating: "x", count: 60))
            if index >= messages - pairs { lines += ["end", "end"] }
        }
        return lines.joined(separator: "\n")
    }
}
