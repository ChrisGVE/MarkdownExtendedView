// ChartParserTests.swift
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

/// The unit tests of the Rust parser for pie and Gantt charts, and what a recording cannot
/// show. `ChartRecordingTests` compares the results for many more sources.
final class ChartParserTests: XCTestCase {
    private func pie(_ source: String) throws -> Graph {
        try PieParser.parse(ScalarText(source)).graph
    }

    private func gantt(_ source: String) throws -> Graph {
        try GanttParser.parse(ScalarText(source)).graph
    }

    func testBasicPieChart() throws {
        let graph = try pie("pie showData\n  title Pets\n  \"Dogs\" : 10\n  Cats : 5")
        XCTAssertEqual(graph.kind, .pie)
        XCTAssertTrue(graph.pieShowData)
        XCTAssertEqual(graph.pieTitle, "Pets")
        XCTAssertEqual(graph.pieSlices, [PieSlice(label: "Dogs", value: 10), PieSlice(label: "Cats", value: 5)])
    }

    func testBasicGanttChart() throws {
        let graph = try gantt("""
            gantt
              title Plan
              section Alpha
              Task A : done, a1, 2020-01-01, 5d
              Task B : after a1, 3d
            """)
        XCTAssertEqual(graph.kind, .gantt)
        XCTAssertEqual(graph.nodes.keys, ["a1", "gantt_1"])
        XCTAssertEqual(graph.edges.map { [$0.from, $0.to] }, [["a1", "gantt_1"]])
        XCTAssertEqual(graph.ganttTasks.map(\.status), [.done, nil])
    }

    func testDisplayModeInFrontMatter() throws {
        let graph = try gantt("""
            ---
            displayMode: compact
            ---
            gantt
              title Plan
              section Alpha
              Task A : a1, 2020-01-01, 5d
            """)
        XCTAssertEqual(graph.kind, .gantt)
        XCTAssertEqual(graph.ganttDisplayMode, "compact")
        XCTAssertEqual(graph.ganttTasks.map(\.label), ["Task A"])
    }

    func testBrokenDirectiveIsASyntaxError() {
        for parse in [PieParser.parse, GanttParser.parse] {
            XCTAssertThrowsError(try parse(ScalarText("%%{init: {}%%\npie"))) {
                XCTAssertTrue($0 is MermaidSyntaxError, "\($0)")
            }
        }
    }

    func testParsersStopWhenCancelled() async {
        for (parse, source) in [(PieParser.parse, "pie\na : 1"), (GanttParser.parse, "gantt\na : 1d")] {
            let result = await Task {
                withUnsafeCurrentTask { $0?.cancel() }
                return try parse(ScalarText(source))
            }.result
            XCTAssertThrowsError(try result.get(), source) {
                XCTAssertTrue($0 is CancellationError, "\(source): \($0)")
            }
        }
    }

    /// Four times the length takes four times as long, and not sixteen times.
    func testLongSourcesAreReadInLinearTime() throws {
        let long = MermaidRenderGuard.maxSourceBytes / 16
        let sources: [(name: String, parse: (ScalarText) throws -> ParsedDiagram, source: (Int) -> String)] = [
            ("slices", PieParser.parse, { "pie\n" + String(repeating: "a:1\n", count: $0 / 4) }),
            ("tasks", GanttParser.parse, { length in
                "gantt\n" + (0..<(length / 16)).map { "a:x\(($0 * 7_919) % 10_007),1d\n" }.joined()
            }),
            ("one task", GanttParser.parse, { "gantt\na:" + String(repeating: "1d,", count: $0 / 3) }),
            ("sections", GanttParser.parse, { "gantt\n" + String(repeating: "section\n", count: $0 / 8) }),
        ]
        for (name, parse, source) in sources {
            let texts = [long / 4, long].map { ScalarText(source($0)) }
            // A disturbed measurement gets two more chances; quadratic time fails all.
            let isLinear = try (0..<3).contains { _ in
                let times = try texts.map { text in try ProcessorTime.seconds { _ = try parse(text) } }
                return times[1] < times[0] * 8 + 0.005
            }
            XCTAssertTrue(isLinear, name)
        }
    }
}
