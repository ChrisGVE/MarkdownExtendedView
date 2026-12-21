// XYChartModel.swift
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

/// How a series is drawn.
enum XYSeriesKind: Equatable, Sendable {
    case bar
    case line
}

/// One data series of an XY chart.
struct XYSeries: Equatable, Sendable {
    var kind: XYSeriesKind
    var label: String?
    var values: [Float]
}

/// The content of an XY chart.
struct XYChartData: Equatable, Sendable {
    var title: String?
    var xAxisLabel: String?
    var xAxisCategories: [String] = []
    var yAxisLabel: String?
    var yAxisMin: Float?
    var yAxisMax: Float?
    var series: [XYSeries] = []
}
