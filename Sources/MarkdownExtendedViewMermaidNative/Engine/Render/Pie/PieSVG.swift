// PieSVG.swift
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

/// Writes pie charts as SVG, and the picture that can take the place of one.
enum PieSVG {
    /// The complete document for a finished layout.
    ///
    /// Throws `MermaidError.unsupported` for a layout of any other kind,
    /// `MermaidError.internalFailure` when a number in the layout is not finite, and
    /// `CancellationError` when the task is cancelled.
    static func render(_ layout: Layout, theme: Theme, config: LayoutConfig) throws -> String {
        let drawing: SVGMarkup
        switch layout.diagram {
        case let .pie(pie) where layout.kind == .pie:
            drawing = try PieSVGWriter(pie, theme: theme, config: config).drawing()
        case let .error(error) where layout.kind == .pie:
            drawing = PieErrorSVG.drawing(of: error)
        default:
            throw MermaidError.unsupported(layout.kind)
        }
        // The last element is incomplete when the task was cancelled during it.
        try Task.checkCancellation()
        return try SVGDocument.render(layout, theme: theme, config: config, drawing: drawing)
    }
}

/// Writes the elements of one pie chart.
struct PieSVGWriter {
    let pie: PieData
    let theme: Theme
    let config: PieConfig
    let text: SVGTextWriter

    init(_ pie: PieData, theme: Theme, config: LayoutConfig) {
        self.pie = pie
        self.theme = theme
        self.config = config.pie
        text = SVGTextWriter(theme: theme, config: config)
    }

    /// The elements of the chart, from the back to the front.
    func drawing() throws -> SVGMarkup {
        var markup = SVGMarkup()
        if pie.radius <= 0.0 { return markup }
        for slice in pie.slices where slice.isVisible {
            try Task.checkCancellation()
            markup.append(self.slice(slice))
        }
        markup.append(outline())
        for label in try labels() {
            try Task.checkCancellation()
            markup.append(self.label(label))
        }
        for item in pie.legend {
            try Task.checkCancellation()
            markup.append(legendItem(item))
        }
        if let title = pie.title {
            markup.append(text.block(
                title.text, at: LayoutPoint(x: title.x, y: title.y), size: theme.pieTitleTextSize,
                color: theme.pieTitleTextColor, onBaseline: true
            ))
        }
        return markup
    }

    /// A slice, which is a circle when there is no other.
    private func slice(_ slice: PieSliceLayout) -> SVGMarkup {
        let paint: SVGMarkup = """
            \(fill: slice.color) \(stroke: theme.background) \
            stroke-width="\(Float.maximum(theme.pieStrokeWidth, 1.2), .three)" \
            opacity="\(theme.pieOpacity, .three)"
            """
        if slice.span >= PieLayoutEngine.halfCircle * 2.0 - 0.001 {
            return "<circle \(circleAt: pie.center, radius: pie.radius) \(paint)/>"
        }
        return "<path d=\"\(outline(of: slice))\" \(paint)/>"
    }

    /// The path from the centre to the rim, along it and back.
    private func outline(of slice: PieSliceLayout) -> SVGMarkup {
        let start = PieShare.point(at: pie.radius, from: pie.center, angle: slice.startAngle)
        let end = PieShare.point(at: pie.radius, from: pie.center, angle: slice.endAngle)
        let isLarge = slice.span > PieLayoutEngine.halfCircle
        return """
            M \(pie.center.x, .two) \(pie.center.y, .two) L \(start.x, .two) \(start.y, .two) \
            A \(pie.radius, .two) \(pie.radius, .two) 0 \(isLarge ? 1 : 0) 1 \
            \(end.x, .two) \(end.y, .two) Z
            """
    }

    /// The line around the whole pie.
    private func outline() -> SVGMarkup {
        let width = theme.pieOuterStrokeWidth
        guard width > 0.0 else { return SVGMarkup() }
        return """
            <circle \(circleAt: pie.center, radius: pie.radius + width / 2.0) fill="none" \
            \(stroke: theme.pieOuterStrokeColor) stroke-width="\(width, .three)"/>
            """
    }

    private func legendItem(_ item: PieLegendItem) -> SVGMarkup {
        let frame = LayoutRect(x: item.x, y: item.y, width: item.markerSize, height: item.markerSize)
        var markup: SVGMarkup = """
            <rect \(rect: frame) \(fill: item.color) \(stroke: item.color) \
            stroke-width="\(theme.pieStrokeWidth, .three)"/>
            """
        let start = LayoutPoint(
            x: item.x + item.markerSize + config.legendSpacing, y: item.y + item.markerSize / 2.0
        )
        markup.append(text.block(
            item.label, at: start, anchor: .start, size: theme.pieLegendTextSize,
            color: theme.pieLegendTextColor, onBaseline: true
        ))
        return markup
    }
}
