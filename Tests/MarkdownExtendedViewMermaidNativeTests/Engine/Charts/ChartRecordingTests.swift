// ChartRecordingTests.swift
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

/// Compares pie charts with the results of the Rust renderer.
final class PieRecordingTests: XCTestCase {
    func testPieChartsMatchRust() throws {
        let recordings = try ChartRecording.all("pie")
        XCTAssertGreaterThanOrEqual(recordings.filter { $0.name.hasPrefix("generated ") }.count, 200)
        XCTAssertEqual(try ParserFixtures.sources()["pie/basic"], recordings.first?.source)
        for recording in recordings {
            let isDrawn = try recording.assertMatches(
                parse: PieParser.parse,
                layout: { graph, theme, config in
                    config.pie.renderMode == .error
                        ? .pieError(for: graph, config: config)
                        : try PieLayoutEngine.computePieLayout(graph, theme: theme, config: config)
                },
                render: { try PieSVG.render($0, theme: $1, config: $2) }
            )
            XCTAssertTrue(isDrawn, recording.name)
        }
    }
}

/// Compares Gantt charts with the results of the Rust renderer.
final class GanttRecordingTests: XCTestCase {
    func testGanttChartsMatchRust() throws {
        let recordings = try ChartRecording.all("gantt")
        XCTAssertGreaterThanOrEqual(recordings.filter { $0.name.hasPrefix("generated ") }.count, 200)
        XCTAssertEqual(try ParserFixtures.sources()["gantt/basic"], recordings.first?.source)
        var drawnCount = 0
        for recording in recordings {
            let isDrawn = try recording.assertMatches(
                parse: GanttParser.parse,
                layout: { try GanttLayoutEngine.computeGanttLayout($0, theme: $1, config: $2) },
                render: { try GanttSVG.render($0, theme: $1, config: $2) }
            )
            if isDrawn { drawnCount += 1 }
        }
        XCTAssertGreaterThan(drawnCount, 220)
    }
}
