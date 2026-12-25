// ChartEngineTests.swift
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
final class ChartDocumentTests: XCTestCase {
    /// The picture that takes the place of a pie is among them.
    func testPieChartsMatchRust() throws {
        try assertDocumentsMatchRust(of: "pie")
    }

    func testGanttChartsMatchRust() throws {
        try assertDocumentsMatchRust(of: "gantt")
    }

    private func assertDocumentsMatchRust(of kind: String) throws {
        var drawnCount = 0
        for recording in try ChartRecording.all(kind) {
            let source = recording.source
            // The program that recorded the results read each source without checking it for
            // mistakes, and did not apply the settings in it.
            guard let diagram = try? MermaidParser.parse(source), diagram.settings == nil else { continue }
            try recording.assertMatches(
                parse: { _ in diagram },
                layout: { try LayoutEngine.computeLayout(graph: $0, theme: $1, config: $2) },
                render: { _, theme, config in
                    try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: theme, layout: config))
                }
            )
            drawnCount += 1
        }
        XCTAssertGreaterThan(drawnCount, 200, kind)
    }
}

/// Pie and Gantt charts on the whole way from the source to the document.
final class ChartEngineTests: XCTestCase {

    private let pie = "pie title Pets\n\"Dogs\" : 50\n\"Cats\" : 30"
    private let gantt = "gantt\ntitle Plan\nsection Phase\nTask one : a1, 2024-01-01, 30d\nTask two : after a1, 5d"

    // MARK: - Settings

    func testDirectiveChangesTheSettings() throws {
        for source in [pie, gantt] {
            let directive = """
                %%{init: {"theme": "base", "themeVariables": {"primaryTextColor": "#123456", \
                "fontSize": 20}, "preferredAspectRatio": 2}}%%

                """
            var expected = MermaidConfig(theme: .mermaidDefault)
            expected.theme.primaryTextColor = "#123456"
            expected.theme.fontSize = 20
            expected.layout.preferredAspectRatio = 2
            let svg = try MermaidEngine.renderSVG(directive + source, config: MermaidConfig(theme: .modern))
            XCTAssertEqual(svg, try MermaidEngine.renderSVG(source, config: expected))
            XCTAssertNotEqual(svg, try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern)))
        }
    }

    /// The colours of the view are those of the background, and of the axes of a Gantt chart.
    /// The texts of a pie chart have colours of their own, as in the Rust renderer.
    func testOptionsReachTheCharts() throws {
        let options = MermaidRenderOptions(
            colorOverrideMask: [.background, .foreground, .accent], backgroundRGBA: 0x1122_33FF,
            foregroundRGBA: 0x4455_66FF, accentRGBA: 0x7788_99FF
        )
        for (source, colors) in [(pie, ["#112233"]), (gantt, ["#112233", "#445566"])] {
            let result = SwiftRenderBackend().render(code: source, format: .vectorSVG, options: options)
            guard case let .success(.svg(svg), _) = result else { return XCTFail("\(result)") }
            for color in colors { XCTAssertTrue(svg.contains(color), "\(color) in \(source)") }
        }
    }

    // MARK: - Display

    /// The view takes the shape from the `viewBox`, also when a pie has a width of 100%.
    func testChartsHaveTheirSize() throws {
        for source in [pie, gantt] {
            let config = MermaidConfig(theme: .modern)
            let layout = try LayoutEngine.computeLayout(
                graph: MermaidParser.parse(source).graph, theme: config.theme, config: config.layout
            )
            let result = SwiftRenderBackend().render(
                code: source, format: .vectorSVG, options: MermaidRenderOptions()
            )
            guard case let .success(.svg(svg), size) = result else { return XCTFail("\(result)") }
            XCTAssertEqual(size.width, CGFloat(layout.width), accuracy: 0.001)
            XCTAssertEqual(size.height, CGFloat(layout.height), accuracy: 0.001)
            let document = try XCTUnwrap(SVGDisplayDocument(svg: svg))
            XCTAssertEqual(try XCTUnwrap(document.aspectRatio), size.width / size.height, accuracy: 0.001)
        }
    }

    // MARK: - Failures

    func testPartsAreCounted() throws {
        for source in [pie, gantt] {
            let config = MermaidConfig(theme: .modern)
            XCTAssertNoThrow(try MermaidEngine.renderSVG(source, config: config, maxNodes: 2))
            XCTAssertThrowsError(try MermaidEngine.renderSVG(source, config: config, maxNodes: 1)) {
                XCTAssertEqual($0 as? MermaidError, .tooLarge)
            }
        }
    }

    func testCancelledChartsAreErrors() async {
        for source in [pie, gantt] {
            let result = await Task {
                withUnsafeCurrentTask { $0?.cancel() }
                return SwiftRenderBackend().render(
                    code: source, format: .vectorSVG, options: MermaidRenderOptions()
                )
            }.value
            guard case .renderError("render cancelled") = result else { return XCTFail("\(result)") }
        }
    }
}

/// Has a class of its own, because it takes seconds in a debug build.
final class HugeChartTests: XCTestCase {
    /// Sources as long as the view allows give a picture or an error.
    func testHugeSourcesEnd() {
        let word = String(repeating: "W", count: 200_000)
        let sources = [
            "pie\n" + String(repeating: "\"a\" : 1\n", count: 26_000),
            "pie title \(word)\n\"\(word.prefix(50_000))\" : 1",
            "pie\n\"a\" : 1e999\n\"b\" : -1\n\"c\" : nan",
            "gantt\n" + String(repeating: "a : 1d\n", count: 30_000),
            "gantt\ntitle \(word)\nsection \(word.prefix(50_000))\na : 1d",
            "gantt\na : 0001-01-01, 999999999999d\nb : 9999-12-31, 1d",
            "gantt\na : a, after b, 1d\nb : b, after a, 1d",
        ]
        for source in sources {
            let result = SwiftRenderBackend().render(
                code: source, format: .vectorSVG, options: MermaidRenderOptions()
            )
            switch result {
            case let .success(.svg(svg), _):
                XCTAssertNotNil(SVGDisplayDocument(svg: svg), String(source.prefix(40)))
            case .renderError, .parseError:
                break
            default:
                XCTFail("\(source.prefix(40)): \(result)")
            }
        }
    }
}
