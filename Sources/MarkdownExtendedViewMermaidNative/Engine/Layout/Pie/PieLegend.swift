// PieLegend.swift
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

/// The measured lines of the legend, before they have a place.
struct PieLegend {
    private struct Line {
        var label: TextBlock
        var color: String
        var value: Float
    }

    private let lines: [Line]
    /// The distance from one line to the next.
    private let lineHeight: Float
    private let config: PieConfig

    /// Measure one line for each slice of `graph`.
    ///
    /// Throws `CancellationError`.
    init(
        _ graph: Graph, colors: inout SliceColors, theme: Theme, config: LayoutConfig
    ) throws {
        lines = try graph.pieSlices.map { slice in
            try Task.checkCancellation()
            let value = PieLayoutEngine.usableValue(slice.value)
            let text = graph.pieShowData ? "\(slice.label) [\(Self.text(of: value))]" : slice.label
            return Line(
                label: PieLayoutEngine.measure(
                    text, size: theme.pieLegendTextSize, theme: theme, config: config
                ),
                color: colors.color(of: slice.label), value: value
            )
        }
        self.config = config.pie
        lineHeight = Float.maximum(
            config.pie.legendRectSize + config.pie.legendSpacing, theme.pieLegendTextSize * 1.25
        )
    }

    /// The right end of the legend, with a margin, when it starts at `left`.
    func right(from left: Float) -> Float {
        let width = lines.reduce(Float(0)) { Float.maximum($0, $1.label.width) }
        return left + config.legendRectSize + config.legendSpacing + width + config.margin * 0.4
    }

    /// The lines, one below the other, with their middle at `centerY`.
    func items(x: Float, centerY: Float) -> [PieLegendItem] {
        let halfHeight = lineHeight * Float(lines.count) / 2.0
        return lines.enumerated().map { index, line in
            PieLegendItem(
                x: x, y: centerY + (Float(index) * lineHeight - halfHeight), label: line.label,
                color: line.color, markerSize: config.legendRectSize, value: line.value
            )
        }
    }

    /// `value` with two decimals, or with none when it is a whole number.
    private static func text(of value: Float) -> String {
        let rounded = (value * 100.0).rounded() / 100.0
        let isWhole = abs(rounded - rounded.rounded()) < 0.001
        return SVGNumber.text(rounded, places: isWhole ? .zero : .two)
    }
}

/// Gives every name of a slice a colour of its own, as long as there are any left.
struct SliceColors {
    private let palette: [String]
    private var colors: [String: String] = [:]

    /// Throws `MermaidError.internalFailure` when `palette` is empty.
    init(_ palette: [String]) throws {
        guard !palette.isEmpty else {
            throw MermaidError.internalFailure(reason: "the theme has no slice colours")
        }
        self.palette = palette
    }

    /// The colour that `label` has already, or the next one.
    mutating func color(of label: String) -> String {
        if let color = colors[label] { return color }
        let color = palette[colors.count % palette.count]
        colors[label] = color
        return color
    }
}
