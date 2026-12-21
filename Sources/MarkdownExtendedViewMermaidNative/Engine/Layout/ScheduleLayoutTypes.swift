// ScheduleLayoutTypes.swift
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

/// The positioned content of a Gantt chart.
struct GanttLayout: Equatable, Sendable {
    var title: TextBlock?
    var sections: [GanttSectionLayout]
    var tasks: [GanttTaskLayout]
    var timeStart: Float
    var timeEnd: Float
    var chartX: Float
    var chartY: Float
    var chartWidth: Float
    var chartHeight: Float
    var rowHeight: Float
    var labelX: Float
    var labelWidth: Float
    var sectionLabelX: Float
    var sectionLabelWidth: Float
    var taskLabelX: Float
    var taskLabelWidth: Float
    var titleY: Float
    var ticks: [GanttTick]
    var compact: Bool
}

/// A section of a Gantt chart.
struct GanttSectionLayout: Equatable, Sendable {
    var label: TextBlock
    var y: Float
    var height: Float
    var color: String
    var bandColor: String
}

/// A positioned task bar.
struct GanttTaskLayout: Equatable, Sendable {
    var label: TextBlock
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var color: String
    var start: Float
    var duration: Float
    var status: GanttStatus?
}

/// A mark on the time axis.
struct GanttTick: Equatable, Sendable {
    var x: Float
    var label: String
}

/// The positioned content of a timeline.
struct TimelineLayout: Equatable, Sendable {
    var title: TextBlock?
    var titleY: Float
    var events: [TimelineEventLayout]
    var sections: [TimelineSectionLayout]
    var direction: Direction
    var lineY: Float
    var lineStartX: Float
    var lineEndX: Float
    var lineStartY: Float
    var lineEndY: Float
    var width: Float
    var height: Float
}

/// A positioned point in time with its events.
struct TimelineEventLayout: Equatable, Sendable {
    var time: TextBlock
    var events: [TextBlock]
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var circleY: Float
}

/// A positioned section of a timeline.
struct TimelineSectionLayout: Equatable, Sendable {
    var label: TextBlock
    var x: Float
    var y: Float
    var width: Float
    var height: Float
}

/// The positioned content of a user journey.
struct JourneyLayout: Equatable, Sendable {
    var title: TextBlock?
    var titleY: Float
    var actors: [JourneyActorLayout]
    var actorLabelY: Float
    var tasks: [JourneyTaskLayout]
    var sections: [JourneySectionLayout]
    var baseline: JourneyBaseline?
    var scoreRadius: Float
    var actorRadius: Float
    var actorGap: Float
    var cardGapY: Float
    var width: Float
    var height: Float
}

/// An actor in the legend of a user journey.
struct JourneyActorLayout: Equatable, Sendable {
    var name: String
    var color: String
    var x: Float
    var y: Float
    var radius: Float
}

/// A positioned task of a user journey.
struct JourneyTaskLayout: Equatable, Sendable {
    var id: String
    var label: TextBlock
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var score: Float?
    var scoreColor: String
    var scoreY: Float
    var actors: [String]
    var actorY: Float?
    var sectionIdx: Int
}

/// A positioned section of a user journey.
struct JourneySectionLayout: Equatable, Sendable {
    var label: TextBlock
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var color: String
}

/// The horizontal line under the tasks of a user journey.
struct JourneyBaseline: Equatable, Sendable {
    var startX: Float
    var y: Float
    var endX: Float
}
