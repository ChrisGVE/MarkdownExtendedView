// ChartRecording.swift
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

import Foundation
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// A pie or Gantt chart as the Rust renderer, version 0.2.2 (commit 25e03e8), reads,
/// places and draws it.
///
/// `Fixtures/Charts/pie.json` and `gantt.json` hold the diagrams in `Fixtures/Mermaid`, the
/// examples of the Rust repository, the sources of its unit tests, and more than 200 sources
/// made at random. A program that calls `parse_mermaid`, `compute_layout` and `render_svg`
/// of the Rust renderer wrote the results.
struct ChartRecording: Decodable {
    var name: String
    var source: String
    /// `mermaidDefault`, or nothing for the modern theme.
    private var theme: String?
    private var numbers: [String: Float]?
    private var texts: [String: String]?
    /// Every field of the graph, see `GraphDump.linesWithCharts`.
    var graph: [String]
    /// Every field of the layout, see `ChartLayoutDump`.
    var layout: [String]
    /// The document, without its arrowheads, which charts do not use, and its fonts.
    private var svg: String

    static func all(_ kind: String) throws -> [ChartRecording] {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Charts/\(kind).json")
        return try JSONDecoder().decode([ChartRecording].self, from: Data(contentsOf: file))
    }

    /// The theme and the settings that the Rust renderer was given.
    func settings() throws -> (theme: Theme, config: LayoutConfig) {
        var theme: Theme = self.theme == "mermaidDefault" ? .mermaidDefault : .modern
        var config = LayoutConfig()
        for (key, value) in numbers ?? [:] {
            if let field = Self.themeNumbers[key] {
                theme[keyPath: field] = value
            } else if let field = Self.configNumbers[key] {
                config[keyPath: field] = value
            } else {
                XCTAssertEqual(key, "aspectRatio", name)
                config.preferredAspectRatio = value
            }
        }
        for (key, value) in texts ?? [:] {
            switch key {
            case "renderMode": config.pie.renderMode = .error
            case "errorMessage": config.pie.errorMessage = value
            default: theme[keyPath: try XCTUnwrap(Self.themeTexts[key], key)] = value
            }
        }
        return (theme, config)
    }

    private static let themeNumbers: [String: WritableKeyPath<Theme, Float>] = [
        "fontSize": \.fontSize, "pieTitleTextSize": \.pieTitleTextSize,
        "pieSectionTextSize": \.pieSectionTextSize, "pieLegendTextSize": \.pieLegendTextSize,
        "pieStrokeWidth": \.pieStrokeWidth, "pieOuterStrokeWidth": \.pieOuterStrokeWidth,
        "pieOpacity": \.pieOpacity,
    ]
    private static let configNumbers: [String: WritableKeyPath<LayoutConfig, Float>] = [
        "height": \.pie.height, "margin": \.pie.margin, "minPercent": \.pie.minPercent,
        "textPosition": \.pie.textPosition, "legendRectSize": \.pie.legendRectSize,
        "legendSpacing": \.pie.legendSpacing, "labelLineHeight": \.labelLineHeight,
        "iconScale": \.pie.iconScale, "iconTx": \.pie.iconTx, "errorTextX": \.pie.errorTextX,
    ]
    private static let themeTexts: [String: WritableKeyPath<Theme, String>] = [
        "primaryBorderColor": \.primaryBorderColor, "primaryTextColor": \.primaryTextColor,
        "edgeLabelBackground": \.edgeLabelBackground, "background": \.background,
    ]

    // MARK: - Drawing

    /// Whether the Rust renderer wrote a number that is not finite into an attribute. The
    /// Swift renderer reports an error instead.
    var hasNonFiniteNumber: Bool {
        svg.range(of: "=\"[^\"]*\\b(inf|NaN)\\b[^\"]*\"", options: .regularExpression) != nil
    }

    /// The document of the Rust renderer with its texts placed as `SVGTextWriter` does it.
    ///
    /// A text with `dominant-baseline` stands half the height of a lower-case letter lower
    /// than its `y`. The Swift renderer adds this to `y`. The error picture gives sizes with
    /// a unit and anchors in a `style`.
    func comparableSVG() throws -> String {
        let pattern = "<text x=\"([^\"]*)\" y=\"([^\"]*)\" text-anchor=\"(\\w+)\" "
            + "dominant-baseline=\"middle\" font-size=\"([^\"]*)\""
        let expression = try NSRegularExpression(pattern: pattern)
        var result = ""
        var rest = svg.startIndex
        for match in expression.matches(in: svg, range: NSRange(svg.startIndex..., in: svg)) {
            let range = try XCTUnwrap(Range(match.range, in: svg))
            let groups = try (1...4).map { group in
                String(svg[try XCTUnwrap(Range(match.range(at: group), in: svg))])
            }
            let (y, size) = (try XCTUnwrap(Double(groups[1])), try XCTUnwrap(Double(groups[3])))
            let shifted = y + size * Double(SVGTypeface.halfLetterHeight)
            result += svg[rest..<range.lowerBound]
            result += "<text x=\"\(groups[0])\" y=\"\(shifted)\" text-anchor=\"\(groups[2])\" font-size=\"\(groups[3])\""
            rest = range.upperBound
        }
        return (result + svg[rest...])
            .replacingOccurrences(of: "px\" style=\"text-anchor: middle;\"", with: "\" text-anchor=\"middle\"")
            .replacingOccurrences(of: "font-family:[^;]*;", with: "font-family:Arial;", options: .regularExpression)
    }
}

// MARK: - Comparison

extension ChartRecording {
    /// Compare what the Swift renderer makes of the source with the recorded results.
    ///
    /// Graphs and layouts have to be equal in every bit, and drawings element by element.
    /// Returns whether there is a drawing.
    @discardableResult
    func assertMatches(
        parse: (ScalarText) throws -> ParsedDiagram,
        layout place: (Graph, Theme, LayoutConfig) throws -> Layout,
        render: (Layout, Theme, LayoutConfig) throws -> String
    ) throws -> Bool {
        let (theme, config) = try settings()
        let diagram = try parse(ScalarText(source))
        assertSameLines(GraphDump.linesWithCharts(diagram), graph)
        let layout = try place(diagram.graph, theme, config)
        assertSameLines(ChartLayoutDump.lines(layout), self.layout)

        if hasNonFiniteNumber {
            XCTAssertThrowsError(try render(layout, theme, config), name) {
                guard case MermaidError.internalFailure = $0 else { return XCTFail("\(name): \($0)") }
            }
            return false
        }
        let svg = try render(layout, theme, config)
        try assertSameDrawing(svg, layout)
        // The step that cleans a document before it is shown must find nothing to do.
        XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, "\(name) is changed before it is shown")
        return true
    }

    private func assertSameLines(_ actual: [String], _ expected: [String]) {
        XCTAssertEqual(actual.count, expected.count, name)
        if let (line, other) = zip(actual, expected).first(where: { $0 != $1 }) {
            XCTFail("\(name):\n\(line)\nbut Rust has\n\(other)")
        }
    }

    private func assertSameDrawing(_ svg: String, _ layout: Layout) throws {
        let actual = try DrawnElement.elements(of: svg, layout: layout)
        let expected = try DrawnElement.elements(of: comparableSVG(), layout: layout)
        XCTAssertGreaterThan(expected.count, 3, name)
        XCTAssertEqual(actual.count, expected.count, name)
        if let (element, other) = zip(actual, expected).first(where: { $0 != $1 }) {
            XCTFail("\(name):\n\(element)\nbut Rust draws\n\(other)")
        }
    }
}
