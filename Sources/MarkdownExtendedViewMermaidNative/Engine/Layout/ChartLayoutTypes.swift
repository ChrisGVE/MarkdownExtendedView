// ChartLayoutTypes.swift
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

/// The positioned content of a pie chart.
struct PieData: Equatable, Sendable {
    var slices: [PieSliceLayout]
    var legend: [PieLegendItem]
    var center: LayoutPoint
    var radius: Float
    var title: PieTitleLayout?
}

/// A slice of a pie chart, with angles in radians.
struct PieSliceLayout: Equatable, Sendable {
    var label: TextBlock
    var value: Float
    var startAngle: Float
    var endAngle: Float
    var color: String
}

/// A line of the legend of a pie chart.
struct PieLegendItem: Equatable, Sendable {
    var x: Float
    var y: Float
    var label: TextBlock
    var color: String
    var markerSize: Float
    var value: Float
}

/// The title of a pie chart.
struct PieTitleLayout: Equatable, Sendable {
    var x: Float
    var y: Float
    var text: TextBlock
}

/// The positioned content of a quadrant chart.
struct QuadrantLayout: Equatable, Sendable {
    var title: TextBlock?
    var titleY: Float
    var xAxisLeft: TextBlock?
    var xAxisRight: TextBlock?
    var yAxisBottom: TextBlock?
    var yAxisTop: TextBlock?
    var quadrantLabels: QuadrantLabels<TextBlock>
    var points: [QuadrantPointLayout]
    var gridX: Float
    var gridY: Float
    var gridWidth: Float
    var gridHeight: Float
}

/// A positioned point of a quadrant chart.
struct QuadrantPointLayout: Equatable, Sendable {
    var label: TextBlock
    var x: Float
    var y: Float
    var color: String
}

/// The positioned content of an XY chart.
struct XYChartLayout: Equatable, Sendable {
    var title: TextBlock?
    var titleY: Float
    var xAxisLabel: TextBlock?
    var xAxisLabelY: Float
    var yAxisLabel: TextBlock?
    var yAxisLabelX: Float
    /// Category names, placed along `x`.
    var xAxisCategories: [AxisMark]
    /// Tick labels, placed along `y`.
    var yAxisTicks: [AxisMark]
    var bars: [XYChartBarLayout]
    var lines: [XYChartLineLayout]
    var plotX: Float
    var plotY: Float
    var plotWidth: Float
    var plotHeight: Float
    var width: Float
    var height: Float
}

/// A label and its position along an axis.
struct AxisMark: Equatable, Sendable {
    var label: String
    var position: Float
}

/// A bar of an XY chart.
struct XYChartBarLayout: Equatable, Sendable {
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var value: Float
    var color: String
}

/// A line series of an XY chart.
struct XYChartLineLayout: Equatable, Sendable {
    var points: [LayoutPoint]
    var color: String
}
