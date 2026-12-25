// GanttLayoutTests.swift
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

final class GanttLayoutTests: XCTestCase {
    private func graph(_ displayMode: String?, _ tasks: [GanttTask]) -> Graph {
        var graph = Graph(kind: .gantt)
        graph.ganttTitle = "Title"
        graph.ganttDisplayMode = displayMode
        for section in tasks.compactMap(\.section) where !graph.ganttSections.contains(section) {
            graph.ganttSections.append(section)
        }
        graph.ganttTasks = tasks
        return graph
    }

    private func task(
        _ id: String, start: String?, duration: String?, section: String? = "MacOS", status: GanttStatus? = nil
    ) -> GanttTask {
        GanttTask(id: id, label: id, start: start, duration: duration, section: section, status: status)
    }

    private func rows(of graph: Graph) throws -> [Float] {
        let layout = try GanttLayoutEngine.computeGanttLayout(graph, theme: .modern, config: LayoutConfig())
        guard case let .gantt(gantt) = layout.diagram else { throw MermaidError.unsupported(layout.kind) }
        return gantt.tasks.map(\.y)
    }

    // MARK: - Unit tests of the Rust renderer

    private var milestones: [GanttTask] {
        ["2025-09-01", "2026-09-01", "2027-09-01"].map { (date: String) in
            task("until \(date)", start: date, duration: "0d", status: .milestone)
        }
    }

    func testTasksThatDoNotOverlapShareARowInCompactMode() throws {
        XCTAssertEqual(Set(try rows(of: graph("compact", milestones))).count, 1)
    }

    func testOverlappingTasksGetTheirOwnRowsInCompactMode() throws {
        let tasks = ["1y", "2y"].map { (duration: String) in
            task("for \(duration)", start: "2025-09-01", duration: duration)
        }
        XCTAssertEqual(Set(try rows(of: graph("compact", tasks))).count, 2)
    }

    func testEveryTaskHasItsOwnRowOtherwise() throws {
        XCTAssertEqual(Set(try rows(of: graph(nil, milestones))).count, 3)
    }

    // MARK: - Hostile values

    /// Days in the last era that fits, and beyond it, where the arithmetic wraps around as
    /// in the Rust renderer. The recordings hold the results for such dates.
    func testDaysAreTurnedBackIntoDates() {
        for text in ["1970-01-01", "2024-02-29", "2000-12-31", "1600-03-01", "0000-01-01", "5879610-07-11"] {
            let day = GanttCalendar.day(text)
            XCTAssertEqual(day.map(GanttCalendar.text(ofDay:)), text)
        }
        XCTAssertEqual(GanttCalendar.day("1970-01-01"), 0)
        for day in [Int32.min, .min + 1, .max - 1, .max] {
            XCTAssertFalse(GanttCalendar.text(ofDay: day).isEmpty)
        }
    }

    /// No text stops the program: there is a picture, or an error that can be reported.
    func testNoDateOrDurationStopsTheProgram() throws {
        let digits = String(repeating: "9", count: 50)
        let dates = [
            nil, "", "-", "--", "2147483647-12-31", "2147483647-1-1", "\(digits)-1-1", "1-\(digits)-1",
            "2026-02-31", "5881580-07-11", "5881580-07-12", "2026-0-0", "٢٠٢٦-01-01", "0-1-1",
        ]
        let durations = [
            nil, "", "d", "0d", "-1d", "\(digits)d", "0.\(digits)y", "\(digits)y", "...d", "1é", "1e9w",
            "340282350000000000000000000000000000000d", "340282350000000000000000000000000000000y",
        ]
        for date in dates {
            for duration in durations {
                try draw(graph(nil, [
                    task("a", start: date, duration: duration), task("b", start: nil, duration: duration),
                    task("c", start: "2026-01-01", duration: "1d", section: nil),
                ]), .modern)
            }
        }
    }

    func testNoFontSizeStopsTheProgram() throws {
        for size in [0, -1, .leastNonzeroMagnitude, 1e30, .greatestFiniteMagnitude, .infinity, .nan] as [Float] {
            var theme = Theme.modern
            theme.fontSize = size
            try draw(graph("compact", milestones), theme)
        }
    }

    private func draw(_ graph: Graph, _ theme: Theme) throws {
        do {
            let layout = try GanttLayoutEngine.computeGanttLayout(graph, theme: theme, config: LayoutConfig())
            _ = try GanttSVG.render(layout, theme: theme, config: LayoutConfig())
        } catch MermaidError.internalFailure {}
    }

    // MARK: - Large charts

    func testLargeChartStopsWhenCancelled() async {
        let graph = graph("compact", (0..<1_000).map {
            task("Task number \($0)", start: "2026-01-01", duration: "\($0)d")
        })
        let config = LayoutConfig()
        let layoutShare = await ProcessorTime.shareWhenCancelled {
            _ = try? GanttLayoutEngine.computeGanttLayout(graph, theme: .modern, config: config)
        }
        XCTAssertLessThan(layoutShare, 0.3)
        guard let layout = try? GanttLayoutEngine.computeGanttLayout(graph, theme: .modern, config: config)
        else { return XCTFail("no layout") }
        let drawingShare = await ProcessorTime.shareWhenCancelled {
            _ = try? GanttSVG.render(layout, theme: .modern, config: config)
        }
        XCTAssertLessThan(drawingShare, 0.3)
    }
}
