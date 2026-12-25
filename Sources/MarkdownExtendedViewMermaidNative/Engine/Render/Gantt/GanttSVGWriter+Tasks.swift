// GanttSVGWriter+Tasks.swift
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

/// The bars of the tasks and their names.
extension GanttSVGWriter {
    /// Half the width and height of the diamond that stands for a milestone.
    private var milestoneRadius: Float { barHeight * 0.6 }

    /// A bar with its name inside, or beside it when there is no room.
    func task(_ task: GanttTaskLayout) -> SVGMarkup {
        let centerY = task.y + gantt.rowHeight / 2.0
        var markup: SVGMarkup
        if task.status == .milestone {
            markup = milestone(task, centerY: centerY)
        } else {
            markup = bar(task, centerY: centerY)
            if let name = nameInside(task, centerY: centerY) {
                markup.append(name)
                return markup
            }
        }
        markup.append(text.block(
            task.label, at: LayoutPoint(x: nameX(of: task), y: centerY), anchor: .start,
            size: theme.fontSize * 0.85, color: theme.primaryTextColor
        ))
        return markup
    }

    private func bar(_ task: GanttTaskLayout, centerY: Float) -> SVGMarkup {
        let frame = LayoutRect(
            x: task.x, y: centerY - barHeight / 2.0, width: task.width, height: barHeight
        )
        return """
            <rect \(rect: frame) rx="3" \(fill: task.color) \(stroke: theme.primaryBorderColor) \
            stroke-width="1"/>
            """
    }

    private func milestone(_ task: GanttTaskLayout, centerY: Float) -> SVGMarkup {
        let corners = [
            LayoutPoint(x: task.x, y: centerY - milestoneRadius),
            LayoutPoint(x: task.x + milestoneRadius, y: centerY),
            LayoutPoint(x: task.x, y: centerY + milestoneRadius),
            LayoutPoint(x: task.x - milestoneRadius, y: centerY),
        ]
        return """
            <polygon points="\(points: corners)" \(fill: task.color) \
            \(stroke: theme.primaryBorderColor) stroke-width="1"/>
            """
    }

    /// The first line of the name in the middle of the bar; `nil` when it does not fit.
    private func nameInside(_ task: GanttTaskLayout, centerY: Float) -> SVGMarkup? {
        guard let name = task.label.lines.first(where: { !FloatText.trimmed($0[...]).isEmpty })
        else { return nil }
        let size = theme.fontSize * 0.85 * 0.95
        let width = LayoutText.lineWidth(name, fontSize: size, theme: theme)
        let padding = Float.maximum(size * 0.6, 6.0)
        guard task.width >= width + padding * 2.0, barHeight >= size * 1.1 else { return nil }
        return text.line(
            name, at: LayoutPoint(x: task.x + task.width / 2.0, y: centerY), anchor: .middle,
            size: size, color: nameColor(on: task.color), baseline: .middle
        )
    }

    /// White on a dark bar and nearly black on a light one.
    private func nameColor(on fill: String) -> String {
        guard let color = ColorMath.parseColorToHSL(fill) else { return theme.primaryTextColor }
        return color.lightness < 55.0 ? "#FFFFFF" : "#0F172A"
    }

    /// Where a name outside of its bar starts: in its own column, or in compact mode, where
    /// several tasks share a row, right of the bar.
    private func nameX(of task: GanttTaskLayout) -> Float {
        guard gantt.compact else { return gantt.taskLabelX }
        let end = task.status == .milestone ? milestoneRadius : task.width
        return task.x + end + theme.fontSize * 0.4
    }
}
