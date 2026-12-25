// ChartDump.swift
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

@testable import MarkdownExtendedViewMermaidNative

extension GraphDump {
    /// The lines of `diagram`, with one more for each part of a pie or Gantt chart at the
    /// end.
    static func linesWithCharts(_ diagram: ParsedDiagram) -> [String] {
        let graph = diagram.graph
        var rest = diagram
        rest.graph.pieTitle = nil
        rest.graph.pieShowData = false
        rest.graph.pieSlices = []
        rest.graph.ganttTitle = nil
        rest.graph.ganttDisplayMode = nil
        rest.graph.ganttSections = []
        rest.graph.ganttTasks = []
        var lines = lines(rest)
        if graph.kind == .pie {
            lines.append("pie title=\(quoted(graph.pieTitle)) showData=\(graph.pieShowData)")
        }
        lines += graph.pieSlices.map { "slice \(quoted($0.label)) value=\(ChartLayoutDump.number($0.value))" }
        if graph.kind == .gantt {
            lines.append(
                "gantt title=\(quoted(graph.ganttTitle)) displayMode=\(quoted(graph.ganttDisplayMode)) "
                    + "sections=[\(list(graph.ganttSections))]"
            )
        }
        lines += graph.ganttTasks.map { task in
            "task \(quoted(task.id)) label=\(quoted(task.label)) start=\(quoted(task.start)) "
                + "duration=\(quoted(task.duration)) after=\(quoted(task.after)) "
                + "section=\(quoted(task.section)) status=\(ChartLayoutDump.name(task.status))"
        }
        return lines
    }
}

/// Writes the layout of a pie or Gantt chart as text, one line per element, with every
/// field.
///
/// The program that recorded the results of the Rust renderer writes the same format.
/// Numbers appear as their bit patterns.
enum ChartLayoutDump {
    static func lines(_ layout: Layout) -> [String] {
        let head = "layout \(name(layout.kind)) size=\(numbers(layout.width, layout.height)) "
            + "nodes=\(layout.nodes.count) edges=\(layout.edges.count) subgraphs=\(layout.subgraphs.count)"
        switch layout.diagram {
        case let .pie(pie): return [head] + lines(pie)
        case let .gantt(gantt): return [head] + lines(gantt)
        case let .error(error): return [head, line(error)]
        default: return [head, "another kind"]
        }
    }

    private static func lines(_ pie: PieData) -> [String] {
        var lines = ["pie center=\(numbers(pie.center.x, pie.center.y)) radius=\(number(pie.radius))"]
        if let title = pie.title {
            lines.append("title \(numbers(title.x, title.y)) \(text(title.text))")
        }
        lines += pie.slices.map {
            "slice \(text($0.label)) value=\(number($0.value)) angles=\(numbers($0.startAngle, $0.endAngle)) "
                + "color=\(GraphDump.quoted($0.color))"
        }
        return lines + pie.legend.map {
            "legend \(numbers($0.x, $0.y)) \(text($0.label)) marker=\(number($0.markerSize)) "
                + "value=\(number($0.value)) color=\(GraphDump.quoted($0.color))"
        }
    }

    private static func lines(_ gantt: GanttLayout) -> [String] {
        var lines = [
            "gantt time=\(numbers(gantt.timeStart, gantt.timeEnd)) "
                + "chart=\(numbers(gantt.chartX, gantt.chartY, gantt.chartWidth, gantt.chartHeight)) "
                + "row=\(number(gantt.rowHeight)) labels=\(numbers(gantt.labelX, gantt.labelWidth)) "
                + "sectionLabels=\(numbers(gantt.sectionLabelX, gantt.sectionLabelWidth)) "
                + "taskLabels=\(numbers(gantt.taskLabelX, gantt.taskLabelWidth)) "
                + "titleY=\(number(gantt.titleY)) compact=\(gantt.compact)",
        ]
        if let title = gantt.title { lines.append("title \(text(title))") }
        lines += gantt.sections.map {
            "section \(text($0.label)) rows=\(numbers($0.y, $0.height)) color=\(GraphDump.quoted($0.color)) "
                + "band=\(GraphDump.quoted($0.bandColor))"
        }
        lines += gantt.tasks.map {
            "task \(text($0.label)) frame=\(numbers($0.x, $0.y, $0.width, $0.height)) "
                + "color=\(GraphDump.quoted($0.color)) start=\(number($0.start)) "
                + "duration=\(number($0.duration)) status=\(name($0.status))"
        }
        return lines + gantt.ticks.map { "tick \(number($0.x)) \(GraphDump.quoted($0.label))" }
    }

    private static func line(_ error: ErrorLayout) -> String {
        "error viewBox=\(numbers(error.viewboxWidth, error.viewboxHeight)) "
            + "shown=\(numbers(error.renderWidth, error.renderHeight)) "
            + "text=\(numbers(error.textX, error.textY, error.textSize)) "
            + "version=\(numbers(error.versionX, error.versionY, error.versionSize)) "
            + "icon=\(numbers(error.iconScale, error.iconTx, error.iconTy)) "
            + "message=\(GraphDump.quoted(error.message)) \(GraphDump.quoted(error.version))"
    }

    // MARK: - Formatting

    static func number(_ value: Float) -> String {
        if value.isNaN { return "nan" }
        let digits = String(value.bitPattern, radix: 16)
        return String(repeating: "0", count: 8 - digits.count) + digits
    }

    /// The name of an enumeration case with an upper-case first letter.
    static func name<Value>(_ value: Value?) -> String {
        guard let value else { return "-" }
        let name = String(describing: value)
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    private static func numbers(_ values: Float...) -> String {
        values.map(number).joined(separator: ",")
    }

    private static func text(_ block: TextBlock) -> String {
        "[\(GraphDump.list(block.lines))] \(numbers(block.width, block.height))"
    }
}
