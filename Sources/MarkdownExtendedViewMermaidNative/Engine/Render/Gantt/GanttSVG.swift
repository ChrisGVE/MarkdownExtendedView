// GanttSVG.swift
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

/// Writes Gantt charts as SVG.
enum GanttSVG {
    /// The complete document for a finished layout.
    ///
    /// Throws `MermaidError.unsupported` for a layout of any other kind,
    /// `MermaidError.internalFailure` when a number in the layout is not finite, and
    /// `CancellationError` when the task is cancelled.
    static func render(_ layout: Layout, theme: Theme, config: LayoutConfig) throws -> String {
        guard layout.kind == .gantt, case let .gantt(gantt) = layout.diagram else {
            throw MermaidError.unsupported(layout.kind)
        }
        let drawing = try GanttSVGWriter(gantt, theme: theme, config: config).drawing()
        // The last element is incomplete when the task was cancelled during it.
        try Task.checkCancellation()
        return try SVGDocument.render(layout, theme: theme, config: config, drawing: drawing)
    }
}

/// Writes the elements of one Gantt chart.
struct GanttSVGWriter {
    /// The colour of the grid, whatever the theme.
    private static let gridColor = "#E2E8F0"

    let gantt: GanttLayout
    let theme: Theme
    let text: SVGTextWriter
    let barHeight: Float

    init(_ gantt: GanttLayout, theme: Theme, config: LayoutConfig) {
        self.gantt = gantt
        self.theme = theme
        text = SVGTextWriter(theme: theme, config: config)
        barHeight = Float.maximum(
            Float.minimum(gantt.rowHeight * 0.82, gantt.rowHeight - 4.0), theme.fontSize * 1.1
        )
    }

    private var chartRight: Float { gantt.chartX + gantt.chartWidth }
    private var chartBottom: Float { gantt.chartY + gantt.chartHeight }

    /// The elements of the chart, from the back to the front.
    func drawing() throws -> SVGMarkup {
        var markup = SVGMarkup()
        if let title = gantt.title {
            let center = LayoutPoint(x: gantt.chartX + gantt.chartWidth / 2.0, y: gantt.titleY)
            markup.append(text.block(title, at: center, color: theme.primaryTextColor))
        }
        markup.append(axes())
        for section in gantt.sections {
            try Task.checkCancellation()
            markup.append(self.section(section))
        }
        for y in rowLines() {
            try Task.checkCancellation()
            markup.append(line(from: (0.0, y), to: (chartRight + gantt.labelX, y)))
        }
        for task in gantt.tasks {
            try Task.checkCancellation()
            markup.append(self.task(task))
        }
        return markup
    }

    // MARK: - Grid

    private func line(
        from start: (x: Float, y: Float), to end: (x: Float, y: Float), color: String = gridColor
    ) -> SVGMarkup {
        let (start, end) = (LayoutPoint(x: start.x, y: start.y), LayoutPoint(x: end.x, y: end.y))
        return "<line \(lineFrom: start, to: end) \(stroke: color) stroke-width=\"1\"/>"
    }

    /// The marks of the time axis with their labels, then both axes.
    private func axes() -> SVGMarkup {
        var markup = SVGMarkup()
        for tick in gantt.ticks {
            markup.append(line(from: (tick.x, gantt.chartY), to: (tick.x, chartBottom)))
            markup.append(text.line(
                tick.label, at: LayoutPoint(x: tick.x, y: chartBottom + gantt.rowHeight * 0.85),
                anchor: .middle, size: theme.fontSize * 0.8, color: theme.textColor
            ))
        }
        markup.append(line(
            from: (gantt.chartX, chartBottom), to: (chartRight, chartBottom), color: theme.lineColor
        ))
        markup.append(line(from: (gantt.chartX, gantt.chartY), to: (gantt.chartX, chartBottom)))
        return markup
    }

    /// The heights of the lines between the rows, from the top to the bottom, without
    /// those that nearly coincide with the one before.
    private func rowLines() -> [Float] {
        var heights = [gantt.chartY]
        for section in gantt.sections { heights += [section.y, section.y + section.height] }
        heights += gantt.tasks.map(\.y)
        heights.append(chartBottom)
        heights.sort()
        var lines: [Float] = []
        for height in heights {
            if let last = lines.last, abs(height - last) < 0.5 { continue }
            lines.append(height)
        }
        return lines
    }

    // MARK: - Sections

    /// The background of a section, a bar in its colour at the left end, and its name.
    private func section(_ section: GanttSectionLayout) -> SVGMarkup {
        func background(x: Float, width: Float, color: String, opacity: Float) -> SVGMarkup {
            let frame = LayoutRect(x: x, y: section.y, width: width, height: section.height)
            return "<rect \(rect: frame) \(fill: color, opacity: opacity) stroke=\"none\"/>"
        }
        var markup = background(x: 0.0, width: gantt.chartX, color: section.bandColor, opacity: 0.22)
        markup.append(background(
            x: gantt.chartX, width: gantt.chartWidth, color: section.bandColor, opacity: 0.12
        ))
        markup.append(background(
            x: 0.0, width: Float.maximum(theme.fontSize * 0.3, 3.0), color: section.color, opacity: 0.9
        ))
        let y = Float.minimum(
            section.y + gantt.rowHeight * 0.55, section.y + section.height - gantt.rowHeight * 0.45
        )
        markup.append(text.block(
            section.label, at: LayoutPoint(x: gantt.sectionLabelX, y: y), anchor: .start,
            size: theme.fontSize * 0.9, color: theme.primaryTextColor
        ))
        return markup
    }
}
