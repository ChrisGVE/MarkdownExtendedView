// PieLayoutEngine.swift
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

/// Lays out pie charts: the slices around their centre, and the legend on the right.
enum PieLayoutEngine {

    /// Half a circle. Written out because `Float.pi` is rounded towards 0.
    static let halfCircle: Float = 3.14159265358979

    /// Place the slices of `graph`, the largest first, and the legend in source order.
    ///
    /// Values that are negative, infinite or no number count as 0. A slice below the
    /// smallest share that `config` allows is in the legend only.
    ///
    /// - Throws: `MermaidError.internalFailure` when `theme` has no slice colours;
    ///   `CancellationError`.
    static func computePieLayout(
        _ graph: Graph, theme: Theme, config: LayoutConfig
    ) throws -> Layout {
        let title = graph.pieTitle.map {
            measure($0, size: theme.pieTitleTextSize, theme: theme, config: config)
        }
        // Slices take their colours before the legend, so the largest has the first one.
        var colors = try SliceColors(theme.pieColors)
        let total = total(of: graph.pieSlices)
        let slices = try sliceLayouts(
            graph, total: total, colors: &colors, theme: theme, config: config
        )
        let legend = try PieLegend(graph, colors: &colors, theme: theme, config: config)

        let height = Float.maximum(config.pie.height, 1.0)
        let center = LayoutPoint(x: height / 2.0, y: height / 2.0)
        let radius = Float.maximum(height / 2.0 - config.pie.margin, 1.0)
        let legendX = center.x + radius + config.pie.margin * 0.6 + widthOfNamesOnTheRight(
            of: slices, total: total, radius: radius, sliceCount: graph.pieSlices.count,
            theme: theme, config: config.pie
        )
        try Task.checkCancellation()
        return Layout(
            kind: graph.kind, nodes: SortedMap(), edges: [], subgraphs: [],
            width: Float.maximum(legend.right(from: legendX), 200.0), height: height,
            diagram: .pie(PieData(
                slices: slices, legend: legend.items(x: legendX, centerY: center.y),
                center: center, radius: radius,
                title: title.map {
                    PieTitleLayout(x: center.x, y: center.y - (height - 50.0) / 2.0, text: $0)
                }
            ))
        )
    }

    /// The sum of all values, or the number of slices when it is 0.
    private static func total(of slices: [PieSlice]) -> Float {
        let sum = slices.reduce(Float(0)) { $0 + usableValue($1.value) }
        return sum > 0.0 ? sum : Float(max(slices.count, 1))
    }

    private static func sliceLayouts(
        _ graph: Graph, total: Float, colors: inout SliceColors, theme: Theme, config: LayoutConfig
    ) throws -> [PieSliceLayout] {
        var shown: [(index: Int, label: String, value: Float)] = []
        for (index, slice) in graph.pieSlices.enumerated() {
            let value = usableValue(slice.value)
            guard value / total * 100.0 >= config.pie.minPercent else { continue }
            shown.append((index, slice.label, value))
        }
        shown.sort { $0.value == $1.value ? $0.index < $1.index : $0.value > $1.value }
        var angle: Float = 0.0
        return try shown.map { slice in
            try Task.checkCancellation()
            let start = angle
            angle += slice.value / total * halfCircle * 2.0
            return PieSliceLayout(
                label: measure(slice.label, size: theme.pieSectionTextSize, theme: theme, config: config),
                value: slice.value, startAngle: start, endAngle: angle,
                color: colors.color(of: slice.label)
            )
        }
    }

    /// The room for the names that stand to the right of the pie; 0 when there are none.
    private static func widthOfNamesOnTheRight(
        of slices: [PieSliceLayout], total: Float, radius: Float, sliceCount: Int, theme: Theme,
        config: PieConfig
    ) -> Float {
        var width: Float = 0.0
        for slice in slices where slice.isVisible {
            let share = PieShare(slice, total: total, sliceCount: sliceCount)
            if share.hasNameOutside(radius: radius, theme: theme), share.isOnTheRight {
                width = Float.maximum(width, slice.label.width)
            }
        }
        return width > 0.0 ? width + config.margin * 0.35 : 0.0
    }

    // MARK: - Shared with the legend

    static func measure(
        _ text: String, size: Float, theme: Theme, config: LayoutConfig
    ) -> TextBlock {
        LayoutText.measureLabel(
            text, fontSize: size, config: config, wrap: false, fontFamily: theme.fontFamily
        )
    }

    static func usableValue(_ value: Float) -> Float {
        value.isFinite ? Float.maximum(value, 0.0) : 0.0
    }
}

extension PieSliceLayout {
    /// The angle that the slice takes.
    var span: Float { abs(endAngle - startAngle) }

    /// Whether the slice is wide enough to be drawn.
    var isVisible: Bool { span > 0.0001 }
}
