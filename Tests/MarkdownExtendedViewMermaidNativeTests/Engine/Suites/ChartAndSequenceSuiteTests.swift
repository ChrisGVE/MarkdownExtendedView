// ChartAndSequenceSuiteTests.swift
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

/// The tests of the Rust renderer that draw a sequence diagram, a pie chart or a Gantt chart,
/// with the same tolerances.
///
/// `SequenceSuiteTests`, `PieLayoutTests` and `GanttLayoutTests` have those of the layouts.
final class ChartAndSequenceSuiteTests: XCTestCase {

    // MARK: Diagrams of the Rust repository

    /// `SequenceSuiteTests` checks that the labels of these sequences are clear of lifelines.
    func testFixturesAreWellMade() throws {
        for name in ["gantt/basic", "pie/basic", "sequence/basic", "sequence/frames"] {
            let source = try fixture(name)
            LayoutChecks.assertWellFormed(try layout(of: source), name)
            let svg = try assertDrawable(source, name)
            for part in ["NaN", "inf"] { XCTAssertFalse(svg.contains(part), "\(name): contains \(part)") }
        }
    }

    func testRepositoryDiagramsSatisfyTheInvariants() throws {
        var names = ["basic", "frames", "nested_alt"].map { "sequence/\($0)" }
        for name in names { try assertDrawable(try fixture(name), name) }
        for document in try SequenceDocument.all() where document.isFromRepository {
            try assertDrawable(document.source, document.name)
            names.append(document.name)
        }
        for kind in ["pie", "gantt"] {
            for chart in try ChartRecording.all(kind) where chart.name.hasPrefix("repository ") {
                try assertDrawable(chart.source, chart.name)
                names.append(chart.name)
            }
        }
        XCTAssertEqual(names.count, 25)
    }

    /// The conditions of nested frames can be wider than their frame.
    func testNestedAltWithWideSectionLabelsIsDrawn() throws {
        let svg = try MermaidEngine.renderSVG(
            fixture("sequence/nested_alt"), config: MermaidConfig(theme: .mermaidDefault)
        )
        LayoutChecks.assertDocument(svg, "nested_alt")
        for part in ["NaN", "inf"] { XCTAssertFalse(svg.contains(part), part) }
    }

    func testBasicSequenceHasTheFrameOfMermaid() throws {
        let svg = try MermaidEngine.renderSVG(
            fixture("sequence/basic"), config: MermaidConfig(theme: .modern)
        )
        let start = try XCTUnwrap(svg.range(of: "viewBox=\""))
        let box = svg[start.upperBound...].prefix { $0 != "\"" }.split(separator: " ").compactMap { Float($0) }
        XCTAssertEqual(box.count, 4)
        let expected: [(Float, Float)] = [(-50, 0.01), (-10, 0.01), (450, 0.01), (265, 8)]
        for (value, (number, tolerance)) in zip(box, expected) {
            XCTAssertEqual(value, number, accuracy: tolerance)
        }
    }

    // MARK: Values that a source cannot have

    func testSlicesThatAreNotFinite() throws {
        var graph = Graph()
        graph.kind = .pie
        graph.pieSlices = [PieSlice(label: "bad", value: .infinity), PieSlice(label: "nan", value: .nan)]
        let layout = try LayoutEngine.computeLayout(graph: graph, theme: .modern, config: LayoutConfig())
        XCTAssertEqual(try LayoutInvariants.validateLayoutInvariants(layout), [])
        let svg = try PieSVG.render(layout, theme: .modern, config: LayoutConfig())
        XCTAssertNil(LayoutChecks.notFiniteAttribute(in: svg))
    }

    func testParticipantsWithoutANodeGetOne() throws {
        var graph = Graph()
        graph.kind = .sequence
        graph.sequenceParticipants = ["Alice", "Bob"]
        let layout = try LayoutEngine.computeLayout(graph: graph, theme: .modern, config: LayoutConfig())
        XCTAssertEqual(layout.nodes.keys.sorted(), ["Alice", "Bob"])
    }

    // MARK: Whole renders

    func testSequenceDiagramIsDrawn() throws {
        for source in [
            "sequenceDiagram\n            Alice->>Bob: Hello\n            Bob-->>Alice: Hi",
            "sequenceDiagram\nparticipant Alice\nparticipant Bob\nAlice->>Bob: hi\n",
        ] {
            let svg = try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern))
            XCTAssertTrue(svg.contains("<svg"), source)
        }
    }

    func testPieChartIsDrawn() throws {
        let source = """
            pie showData
                        title Pets
                        "Dogs" : 10
                        Cats : 5
            """
        let svg = try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern))
        XCTAssertTrue(svg.contains("<svg"))
        XCTAssertTrue(svg.contains("Dogs"))
        XCTAssertFalse(svg.contains("Syntax error in text"))
    }

    // MARK: Helpers

    private func fixture(_ name: String) throws -> String {
        try XCTUnwrap(ParserFixtures.sources()[name], name)
    }

    private func layout(of source: String) throws -> Layout {
        try LayoutEngine.computeLayout(
            graph: MermaidParser.parse(source).graph, theme: .modern, config: LayoutConfig()
        )
    }

    /// The rules of the renderer itself hold for the layout, and the document is complete.
    @discardableResult
    private func assertDrawable(_ source: String, _ name: String) throws -> String {
        let errors = try LayoutInvariants.validateLayoutInvariants(layout(of: source))
        XCTAssertEqual(errors.map(\.description), [], name)
        let svg = try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern))
        LayoutChecks.assertDocument(svg, name)
        return svg
    }
}
