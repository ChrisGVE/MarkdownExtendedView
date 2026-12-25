// GanttLayoutEngine.swift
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

/// Lays out Gantt charts: a row for each task, names on the left and a time axis below.
enum GanttLayoutEngine {

    /// Place the sections and tasks of `graph` in source order.
    ///
    /// In compact mode, tasks of a section that do not overlap share a row.
    ///
    /// A length or a date can be so large that a position is infinite. Such a layout is
    /// returned as well, and `GanttSVG` refuses to draw it.
    ///
    /// Throws `CancellationError`.
    static func computeGanttLayout(
        _ graph: Graph, theme: Theme, config: LayoutConfig
    ) throws -> Layout {
        let labels = try GanttLabels(graph, theme: theme, config: config)
        let timing = try GanttTiming(graph.ganttTasks)
        let frame = GanttFrame(graph, labels: labels, theme: theme)
        let scale = frame.chartWidth / timing.length

        var rows = GanttRows(
            labels: labels, colors: try GanttColors(theme: theme, sections: graph.ganttSections),
            frame: frame, timing: timing, scale: scale
        )
        for (index, task) in graph.ganttTasks.enumerated() {
            try Task.checkCancellation()
            rows.add(task, at: index)
        }
        rows.closeSection()

        let ticks = timing.ticks(x: frame.chartX, scale: scale)
        let axisHeight = frame.rowHeight * 0.9 + theme.fontSize
        // A measurement can be incomplete when the task was cancelled during it.
        try Task.checkCancellation()
        return Layout(
            kind: graph.kind, nodes: SortedMap(), edges: [], subgraphs: [],
            width: frame.chartX + frame.chartWidth
                + marginOnTheRight(ticks, frame: frame, theme: theme, config: config),
            height: rows.bottom + frame.padding + axisHeight,
            diagram: .gantt(chart(labels, frame: frame, timing: timing, rows: rows, ticks: ticks))
        )
    }

    private static func chart(
        _ labels: GanttLabels, frame: GanttFrame, timing: GanttTiming, rows: GanttRows,
        ticks: [GanttTick]
    ) -> GanttLayout {
        GanttLayout(
            title: labels.title, sections: rows.sections, tasks: rows.tasks,
            timeStart: timing.start, timeEnd: timing.end,
            chartX: frame.chartX, chartY: frame.chartY,
            chartWidth: frame.chartWidth, chartHeight: rows.bottom - frame.chartY,
            rowHeight: frame.rowHeight,
            labelX: frame.padding, labelWidth: frame.labelWidth,
            sectionLabelX: frame.padding, sectionLabelWidth: frame.sectionLabelWidth,
            taskLabelX: frame.taskLabelX, taskLabelWidth: frame.taskLabelWidth,
            titleY: frame.chartY - frame.rowHeight * 0.6, ticks: ticks, compact: frame.isCompact
        )
    }

    /// Room for half of the last date, and in compact mode for the name of a task beside
    /// its bar.
    private static func marginOnTheRight(
        _ ticks: [GanttTick], frame: GanttFrame, theme: Theme, config: LayoutConfig
    ) -> Float {
        let halfTick = ticks.reduce(Float(0)) { widest, tick in
            let label = LayoutText.measureLabel(
                tick.label, fontSize: theme.fontSize * 0.8, config: config, wrap: false,
                fontFamily: theme.fontFamily
            )
            return Float.maximum(widest, label.width / 2.0)
        }
        let taskLabel = frame.isCompact ? frame.padding + frame.taskLabelWidth : 0.0
        return Float.maximum(
            Float.maximum(halfTick + frame.padding * 0.4, taskLabel), frame.padding
        )
    }
}

/// The measured names of a Gantt chart.
struct GanttLabels {
    let title: TextBlock?
    /// One entry for each task, in their order.
    private(set) var tasks: [TextBlock] = []
    private var sections: [String: TextBlock] = [:]

    /// Throws `CancellationError`.
    init(_ graph: Graph, theme: Theme, config: LayoutConfig) throws {
        title = graph.ganttTitle.map { LayoutText.measureLabel($0, theme: theme, config: config) }
        for task in graph.ganttTasks {
            try Task.checkCancellation()
            tasks.append(LayoutText.measureLabel(task.label, theme: theme, config: config))
            // A section can have thousands of tasks and a long name.
            if let section = task.section, sections[section] == nil {
                sections[section] = LayoutText.measureLabel(section, theme: theme, config: config)
            }
        }
    }

    /// The name of a section with tasks.
    func section(_ name: String) -> TextBlock {
        sections[name] ?? TextBlock(lines: [name], width: 0.0, height: 0.0)
    }

    var widestTask: Float { tasks.reduce(0.0) { Float.maximum($0, $1.width) } }

    var widestSection: Float { sections.values.reduce(0.0) { Float.maximum($0, $1.width) } }
}

/// The columns of a Gantt chart and the height of its rows.
struct GanttFrame {
    let padding: Float
    let rowHeight: Float
    let sectionLabelWidth: Float
    let taskLabelWidth: Float
    let taskLabelX: Float
    /// The width of both columns of names with the gap between them.
    let labelWidth: Float
    let chartX: Float
    let chartY: Float
    let chartWidth: Float
    let isCompact: Bool

    init(_ graph: Graph, labels: GanttLabels, theme: Theme) {
        let fontSize = theme.fontSize
        padding = fontSize * 1.25
        rowHeight = Float.maximum(fontSize * 1.5, fontSize + 8.0)
        sectionLabelWidth = labels.widestSection
        taskLabelWidth = Float.maximum(labels.widestTask, fontSize * 6.5)
        let gap: Float = sectionLabelWidth > 0.0 ? fontSize * 0.8 : 0.0
        taskLabelX = padding + sectionLabelWidth + gap
        labelWidth = sectionLabelWidth + gap + taskLabelWidth
        chartX = padding + labelWidth + fontSize * 1.05
        var titleHeight: Float = 0.0
        if let title = labels.title { titleHeight = title.height + padding }
        chartY = titleHeight + padding
        chartWidth = fontSize * 26.0
        isCompact = graph.ganttDisplayMode?.asciiLowercased() == "compact"
    }
}
