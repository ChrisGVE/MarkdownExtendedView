// QuadrantModel.swift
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

/// The content of a quadrant chart.
struct QuadrantData: Equatable, Sendable {
    var title: String?
    var xAxisLeft: String?
    var xAxisRight: String?
    var yAxisBottom: String?
    var yAxisTop: String?
    var quadrantLabels: QuadrantLabels<String> = QuadrantLabels()
    var points: [QuadrantPoint] = []
}

/// A labelled point, with both coordinates in 0...1.
struct QuadrantPoint: Equatable, Sendable {
    var label: String
    var x: Float
    var y: Float
}

/// One optional value per quadrant of a quadrant chart.
///
/// Mermaid numbers the quadrants 1 to 4 in the order of the fields.
struct QuadrantLabels<Label: Equatable & Sendable>: Equatable, Sendable {
    var topRight: Label?
    var topLeft: Label?
    var bottomLeft: Label?
    var bottomRight: Label?

    /// The four values in quadrant order, 1 to 4.
    var inOrder: [Label?] {
        [topRight, topLeft, bottomLeft, bottomRight]
    }
}
