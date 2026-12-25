// GanttRows.swift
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

/// Puts the tasks of a Gantt chart into rows, from the top to the bottom.
struct GanttRows {
    /// A row that later tasks can share in compact mode.
    private struct Lane {
        var y: Float
        /// The end of the last task in the row.
        var end: Float
    }

    let labels: GanttLabels
    let colors: GanttColors
    let frame: GanttFrame
    let timing: GanttTiming
    /// Units of length for each day.
    let scale: Float

    private(set) var sections: [GanttSectionLayout] = []
    private(set) var tasks: [GanttTaskLayout] = []
    /// The lower end of the last row.
    private(set) var bottom: Float
    /// The rows of the section that is open.
    private var lanes: [Lane] = []
    private var currentSection: String?

    init(labels: GanttLabels, colors: GanttColors, frame: GanttFrame, timing: GanttTiming, scale: Float) {
        self.labels = labels
        self.colors = colors
        self.frame = frame
        self.timing = timing
        self.scale = scale
        bottom = frame.chartY
    }

    /// Add `task`, whose place among all tasks is `index`.
    mutating func add(_ task: GanttTask, at index: Int) {
        let color = colors.base(ofSection: task.section, taskAt: index)
        if task.section != currentSection {
            closeSection()
            if let name = task.section { openSection(name, color: color) }
            currentSection = task.section
        }
        let span = timing.spans[index]
        tasks.append(GanttTaskLayout(
            label: labels.tasks[index],
            x: frame.chartX + (span.start - timing.start) * scale, y: takeRow(for: span),
            width: widthOfBar(span), height: frame.rowHeight,
            color: colors.task(task.status, base: color),
            start: span.start, duration: span.duration, status: task.status
        ))
    }

    /// Give the open section, if there is one, its height.
    mutating func closeSection() {
        if currentSection != nil, let last = sections.indices.last {
            sections[last].height = Float.maximum(bottom - sections[last].y, frame.rowHeight)
        }
        lanes = []
    }

    private mutating func openSection(_ name: String, color: String) {
        sections.append(GanttSectionLayout(
            label: labels.section(name), y: bottom, height: 0.0, color: color,
            bandColor: colors.band(color)
        ))
    }

    /// A bar is at least half as wide as a row is high.
    private func widthOfBar(_ span: GanttTiming.Span) -> Float {
        let width = span.duration * scale
        let minimum = frame.rowHeight * 0.5
        return width < minimum ? minimum : width
    }

    /// The upper end of the row for a task: a new one, or in compact mode the first in
    /// which every task has ended before.
    private mutating func takeRow(for span: GanttTiming.Span) -> Float {
        if frame.isCompact, let lane = lanes.firstIndex(where: { span.start >= $0.end }) {
            lanes[lane].end = span.end
            return lanes[lane].y
        }
        let y = bottom
        if frame.isCompact { lanes.append(Lane(y: y, end: span.end)) }
        bottom += frame.rowHeight
        return y
    }
}
