// GanttTiming.swift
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

/// When each task starts and how long it takes, in days since 1970 or, in a chart without
/// dates, in days from its start.
struct GanttTiming {
    struct Span {
        var start: Float
        var duration: Float
        var end: Float { start + duration }
    }

    /// The length of a task that gives none.
    private static let defaultDuration: Float = 3.0
    /// The number of parts into which the marks divide the axis.
    private static let tickIntervals = 4

    /// One entry for each task, in their order.
    private(set) var spans: [Span] = []
    private(set) var start: Float = 0.0
    private(set) var end: Float = 1.0
    private let hasDates: Bool

    /// The time that the axis covers, at least one day.
    var length: Float { Float.maximum(end - start, 1.0) }

    /// A task starts on its date. Without a readable date it starts at the end of the task
    /// that it names with `after`, if that stands before it. Without either it follows all
    /// tasks before it.
    ///
    /// The last case counts from the first date of the chart instead of from 0. So in a
    /// chart with dates the task starts as many days too late as have passed since 1970.
    /// The Rust renderer does the same.
    ///
    /// Throws `CancellationError`.
    init(_ tasks: [GanttTask]) throws {
        // The last date counts when several tasks have the same id.
        var dates: [String: Float] = [:]
        var firstDate: Float?
        for task in tasks {
            try Task.checkCancellation()
            guard let date = task.start.flatMap(GanttCalendar.day).map(Float.init) else { continue }
            dates[task.id] = date
            firstDate = Float.minimum(firstDate ?? date, date)
        }
        hasDates = firstDate != nil

        var ends: [String: Float] = [:]
        var next: Float = 0.0
        spans.reserveCapacity(tasks.count)
        for task in tasks {
            try Task.checkCancellation()
            let duration = task.duration.flatMap(GanttCalendar.duration) ?? Self.defaultDuration
            let start = dates[task.id] ?? task.after.flatMap { ends[$0] }
            let span = Span(
                start: start ?? (firstDate ?? 0.0) + next, duration: Float.maximum(duration, 0.1)
            )
            ends[task.id] = span.end
            next = Float.maximum(next, span.end + 0.5)
            spans.append(span)
        }
        setLimits()
    }

    /// Without tasks the start is the largest number and the end the smallest, as in the
    /// Rust renderer. The axis is still drawn, with all marks in one place.
    private mutating func setLimits() {
        let largest = Float.greatestFiniteMagnitude
        start = spans.reduce(largest) { Float.minimum($0, $1.start) }
        end = spans.reduce(-largest) { Float.maximum($0, $1.end) }
        if !start.isFinite || !end.isFinite { (start, end) = (0.0, 1.0) }
        if abs(end - start) < 0.01 { end = start + 1.0 }
    }

    /// The marks of an axis that starts at `x`, with a date or the number of days.
    func ticks(x: Float, scale: Float) -> [GanttTick] {
        (0...Self.tickIntervals).map { index in
            let time = start + length * Float(index) / Float(Self.tickIntervals)
            let label = hasDates
                ? GanttCalendar.text(ofDay: VisualObjectives.saturated(time.rounded()))
                : SVGNumber.text(time - start, places: .zero)
            return GanttTick(x: x + (time - start) * scale, label: label)
        }
    }
}
