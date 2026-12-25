// ChartSVGTests.swift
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

final class ChartSVGTests: XCTestCase {
    /// Texts that try to leave the place they are written to.
    private static let payloads = [
        "\"/><script>alert(1)</script>", "x\" onload=\"alert(1)", "]]>&#x0;&amp;<!--", "<!DOCTYPE><!ENTITY>",
        "url(https://e.example/a#b)", "</text></svg>", "a\u{0}\u{1}b\\`{}@import",
    ]

    /// The document of a chart whose slices are named in every way: inside, beside the pie
    /// and in the legend.
    private func pie(_ payload: String, theme: Theme = .modern) throws -> String {
        var graph = Graph(kind: .pie)
        graph.pieTitle = payload
        graph.pieSlices = [PieSlice(label: "Large", value: 98), PieSlice(label: payload, value: 2)]
        let config = LayoutConfig()
        let layout = try PieLayoutEngine.computePieLayout(graph, theme: theme, config: config)
        return try PieSVG.render(layout, theme: theme, config: config)
    }

    private func gantt(_ payload: String, theme: Theme = .modern) throws -> String {
        var graph = Graph(kind: .gantt)
        graph.ganttTitle = payload
        graph.ganttSections = [payload]
        graph.ganttTasks = [GanttStatus.crit, .milestone].map {
            GanttTask(
                id: payload, label: payload, start: payload, duration: payload, after: payload,
                section: payload, status: $0
            )
        }
        let config = LayoutConfig()
        let layout = try GanttLayoutEngine.computeGanttLayout(graph, theme: theme, config: config)
        return try GanttSVG.render(layout, theme: theme, config: config)
    }

    /// The Rust renderer writes the name beside a pie without escaping it.
    func testTextsOfTheAuthorStayInTheirPlace() throws {
        let charts: [(draw: (String) throws -> String, count: Int)] = [
            ({ try self.pie($0) }, 3), ({ try self.gantt($0) }, 4),
        ]
        for (draw, count) in charts {
            let names = try Set(PlacedText.lines(in: withoutRoot(draw("plain"))).map(\.color))
            for payload in Self.payloads {
                let svg = try draw(payload)
                XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, payload)
                let lines = try PlacedText.lines(in: withoutRoot(svg))
                XCTAssertEqual(Set(lines.map(\.color)), names, payload)
                let shown = XMLCharacters.removingForbidden(from: payload)
                XCTAssertGreaterThanOrEqual(lines.filter { shown.contains($0.text) }.count, count, payload)
                XCTAssertFalse(svg.contains("<script"), payload)
            }
        }
    }

    func testColoursOfTheAuthorStayInTheirPlace() throws {
        let fields: [WritableKeyPath<Theme, String>] = [
            \.primaryBorderColor, \.primaryTextColor, \.textColor, \.lineColor, \.background,
            \.edgeLabelBackground, \.fontFamily,
        ]
        for payload in Self.payloads + ["hsl(nan, nan%, nan%)", "hsl(inf, inf%, inf%)", ""] {
            var theme = Theme.modern
            for field in fields { theme[keyPath: field] = payload }
            for svg in [try pie("a", theme: theme), try gantt("a", theme: theme)] {
                XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, payload)
                XCTAssertFalse(svg.contains("script") || svg.contains("onload"), payload)
            }
        }
    }

    private func withoutRoot(_ svg: String) -> String {
        String(svg[(svg.firstIndex(of: ">") ?? svg.startIndex)...].dropFirst().dropLast("</svg>".count))
    }

    // MARK: - Other kinds

    func testLayoutsOfOtherKindsAreUnsupported() throws {
        let flowchart = Layout(
            kind: .flowchart, nodes: SortedMap(), edges: [], subgraphs: [], width: 1, height: 1,
            diagram: .graph(stateNotes: [])
        )
        for render in [PieSVG.render, GanttSVG.render] {
            XCTAssertThrowsError(try render(flowchart, .modern, LayoutConfig())) {
                XCTAssertEqual($0 as? MermaidError, .unsupported(.flowchart))
            }
        }
    }

    // MARK: - Display

    /// The view draws the slices, the icon and the texts, and does not stop at any of them.
    func testChartsCanBeShown() async throws {
        let config = LayoutConfig()
        let error = Layout.pieError(for: Graph(kind: .pie), config: config)
        let documents = [
            try pie("Small"), try gantt("Task"), try PieSVG.render(error, theme: .modern, config: config),
        ]
        for svg in documents {
            let size = try XCTUnwrap(SVGSizing.intrinsicSize(fromSVG: svg))
            let png = try await SVGRasterizer.png(
                of: .init(svg: svg, width: Int(size.width), height: Int(size.height))
            )
            XCTAssertGreaterThan(png.count, 1_000)
        }
    }
}
