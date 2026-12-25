// MermaidEngineTests.swift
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

/// Renders sources from the text to the finished document.
final class MermaidEngineTests: XCTestCase {

    private let modern = MermaidConfig(theme: .modern)

    // MARK: - Documents

    /// The layouts are those of the Rust renderer, so the documents show what it draws.
    func testFixturesAreDrawnFromTheLayoutsOfRust() throws {
        // Each takes seconds in a debug build. `LayoutEngineTests` compares their layouts, so
        // only the documents made of the recorded layouts are looked at here.
        let slow = ["flowchart/bidirectional_labels", "flowchart/complex", "flowchart/ports"]
        let sources = try ParserFixtures.sources()
        for recording in try LayoutRecordings.load("diagrams") {
            let layout = try XCTUnwrap(recording.layout, recording.name).layout()
            let svg = try GraphSVG.render(layout, theme: .modern, config: LayoutConfig())
            XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, "\(recording.name) loses something on display")
            if slow.contains(recording.name) { continue }
            let source = try XCTUnwrap(sources[recording.name], recording.name)
            XCTAssertEqual(try MermaidEngine.renderSVG(source, config: modern), svg, recording.name)
        }
    }

    func testEqualSourcesGiveEqualText() throws {
        let names = ["edges to subgraphs", "concurrent states", "classes", "entities"]
        for recording in try LayoutRecordings.load("sources") where names.contains(recording.name) {
            let source = try XCTUnwrap(recording.source, recording.name)
            let config = MermaidConfig(theme: recording.renderTheme, layout: recording.config)
            let first = try MermaidEngine.renderSVG(source, config: config)
            XCTAssertEqual(first, try MermaidEngine.renderSVG(source, config: config), recording.name)
            XCTAssertTrue(SVGSanitizer.sanitize(first) == first, recording.name)
        }
    }

    // MARK: - Settings

    private let chain = "flowchart LR\nA[One] --> B[Two]\nA --> C[Three]"

    /// The directive of a diagram wins over what the caller asks for.
    func testDirectiveChangesTheSettings() throws {
        let directive = """
            %%{init: {"themeVariables": {"primaryColor": "#123456", "fontSize": 20}, \
            "flowchart": {"nodeSpacing": 95, "rankSpacing": 120}}}%%

            """
        var expected = modern
        expected.theme.primaryColor = "#123456"
        expected.theme.fontSize = 20
        expected.layout.nodeSpacing = 95
        expected.layout.rankSpacing = 120

        var asked = modern
        asked.theme.primaryColor = "#abcdef"
        asked.layout.nodeSpacing = 10
        let svg = try MermaidEngine.renderSVG(directive + chain, config: asked)
        XCTAssertEqual(svg, try MermaidEngine.renderSVG(chain, config: expected))
        XCTAssertNotEqual(svg, try MermaidEngine.renderSVG(chain, config: asked))
    }

    func testSettingsAreLimited() throws {
        let directive = "%%{init: {\"themeVariables\": {\"fontSize\": 100000}}}%%\n"
        var largest = modern
        largest.theme.fontSize = MermaidConfig.fontSizeRange.upperBound
        XCTAssertEqual(
            try MermaidEngine.renderSVG(directive + chain, config: modern),
            try MermaidEngine.renderSVG(chain, config: largest)
        )
    }

    // MARK: - Failures

    private func assertError(
        _ expected: MermaidError, line: UInt = #line, _ render: () throws -> String
    ) {
        XCTAssertThrowsError(try render(), line: line) {
            XCTAssertEqual($0 as? MermaidError, expected, line: line)
        }
    }

    func testNodesAreCounted() throws {
        XCTAssertNoThrow(try MermaidEngine.renderSVG(chain, config: modern, maxNodes: 3))
        assertError(.tooLarge) { try MermaidEngine.renderSVG(chain, config: modern, maxNodes: 2) }
        let many = "flowchart LR\n" + (0...Limits.maxNodes).map { "N\($0)" }.joined(separator: "\n")
        assertError(.tooLarge) { try MermaidEngine.renderSVG(many, config: modern) }
    }

    /// Without the font the widths would be estimates, and the picture another one.
    func testUnusableFontIsAnError() {
        let broken = TextMeasurer { [0, 1, 2, 3] }
        XCTAssertThrowsError(try MermaidEngine.renderSVG(chain, config: modern, font: broken)) {
            guard case .internalFailure = $0 as? MermaidError else { return XCTFail("\($0)") }
        }
        // A mistake in the source is reported all the same.
        assertError(.parse(.unclosedSubgraph(openedAt: 2))) {
            try MermaidEngine.renderSVG("flowchart LR\nsubgraph S\nA", config: modern, font: broken)
        }
    }

    func testOtherKindsAreUnsupported() {
        assertError(.unsupported(.sankey)) {
            try MermaidEngine.renderSVG("sankey-beta\nA,B,1", config: modern)
        }
        assertError(.unsupported(.timeline)) {
            try MermaidEngine.renderSVG("timeline\n2025 : A", config: modern)
        }
        assertError(.unsupported(nil)) { try MermaidEngine.renderSVG("no diagram", config: modern) }
    }
}
