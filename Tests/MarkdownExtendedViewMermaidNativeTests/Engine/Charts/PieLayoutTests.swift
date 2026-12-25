// PieLayoutTests.swift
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

final class PieLayoutTests: XCTestCase {
    private func graph(_ slices: [(String, Float)], title: String? = "Title") -> Graph {
        var graph = Graph(kind: .pie)
        graph.pieTitle = title
        graph.pieShowData = true
        graph.pieSlices = slices.map { PieSlice(label: $0.0, value: $0.1) }
        return graph
    }

    private func pie(_ graph: Graph) throws -> PieData {
        let layout = try PieLayoutEngine.computePieLayout(graph, theme: .modern, config: LayoutConfig())
        guard case let .pie(pie) = layout.diagram else { throw MermaidError.unsupported(layout.kind) }
        return pie
    }

    /// A test of the layout suite of the Rust renderer.
    func testNamesBesideThePieDoNotReachTheLegend() throws {
        let pie = try pie(graph([("Dogs", 386), ("Cats", 85.9), ("Rats", 15)], title: nil))
        let legendStart = try XCTUnwrap(pie.legend.map(\.x).min())
        let nameEnds = pie.slices.filter { $0.span < 0.4 && cos(($0.startAngle + $0.endAngle) / 2) >= 0 }
            .map { pie.center.x + pie.radius + $0.label.width }
        XCTAssertEqual(nameEnds.count, 1)
        XCTAssertGreaterThan(legendStart, try XCTUnwrap(nameEnds.max()))
    }

    /// The whole pie is one slice when the other values cannot be used.
    func testValuesThatAreNoAmountCountAsZero() throws {
        let pie = try pie(graph([("a", .nan), ("b", -4), ("c", 2), ("d", .infinity), ("e", -.infinity)]))
        XCTAssertEqual(pie.slices.map(\.value), [2])
        XCTAssertEqual(pie.slices.map(\.label.lines), [["c"]])
        XCTAssertEqual(pie.legend.map(\.value), [0, 0, 2, 0, 0])
        XCTAssertEqual(pie.legend.first?.label.lines, ["a [0]"])
    }

    /// No number stops the program: there is a picture, or an error that can be reported.
    func testNoNumberStopsTheProgram() throws {
        let numbers: [Float] = [
            0, -1, .leastNonzeroMagnitude, 1e30, .greatestFiniteMagnitude, .infinity, -.infinity, .nan,
        ]
        let sizes: [WritableKeyPath<Theme, Float>] = [
            \.fontSize, \.pieTitleTextSize, \.pieSectionTextSize, \.pieLegendTextSize, \.pieStrokeWidth,
            \.pieOuterStrokeWidth, \.pieOpacity,
        ]
        let settings: [WritableKeyPath<LayoutConfig, Float>] = [
            \.pie.height, \.pie.margin, \.pie.minPercent, \.pie.textPosition, \.pie.legendRectSize,
            \.pie.legendSpacing, \.labelLineHeight, \.pie.iconScale, \.pie.errorViewboxWidth,
        ]
        func draw(_ graph: Graph, _ theme: Theme, _ config: LayoutConfig) throws {
            do {
                let chart = try PieLayoutEngine.computePieLayout(graph, theme: theme, config: config)
                _ = try PieSVG.render(chart, theme: theme, config: config)
                _ = try PieSVG.render(.pieError(for: graph, config: config), theme: theme, config: config)
            } catch MermaidError.internalFailure {}
        }
        for number in numbers {
            for other in numbers {
                try draw(graph([("a", number), ("b", other), ("c", 1)]), .modern, LayoutConfig())
            }
            for field in sizes {
                var theme = Theme.modern
                theme[keyPath: field] = number
                try draw(graph([("a", 90), ("b", 2), ("c", 1)]), theme, LayoutConfig())
            }
            for field in settings {
                var config = LayoutConfig()
                config[keyPath: field] = number
                try draw(graph([("a", 90), ("b", 2), ("c", 1)]), .modern, config)
            }
        }
    }

    func testThemeWithoutColoursIsAnError() {
        var theme = Theme.modern
        theme.pieColors = []
        XCTAssertThrowsError(
            try PieLayoutEngine.computePieLayout(graph([("a", 1)]), theme: theme, config: LayoutConfig())
        ) {
            guard case MermaidError.internalFailure = $0 else { return XCTFail("\($0)") }
        }
    }

    func testLargeChartStopsWhenCancelled() async {
        let graph = graph((0..<1_000).map { ("Slice number \($0)", 1) })
        let config = LayoutConfig()
        let layoutShare = await ProcessorTime.shareWhenCancelled {
            _ = try? PieLayoutEngine.computePieLayout(graph, theme: .modern, config: config)
        }
        XCTAssertLessThan(layoutShare, 0.3)
        guard let layout = try? PieLayoutEngine.computePieLayout(graph, theme: .modern, config: config)
        else { return XCTFail("no layout") }
        let drawingShare = await ProcessorTime.shareWhenCancelled {
            _ = try? PieSVG.render(layout, theme: .modern, config: config)
        }
        XCTAssertLessThan(drawingShare, 0.3)
    }
}
