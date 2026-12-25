// PieShare.swift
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

import Foundation

/// The part of the whole pie that a slice stands for, and where it is labelled.
struct PieShare {
    /// From this number of slices on, no slice is labelled outside.
    private static let sliceCountWithoutNames = 4

    let percent: Float
    /// The percentage without decimals, such as `25%`.
    let percentText: String
    /// The angle in the middle of the slice.
    let middleAngle: Float
    private let span: Float
    private let mayHaveNameOutside: Bool

    /// - Parameter sliceCount: The number of slices in the source.
    init(_ slice: PieSliceLayout, total: Float, sliceCount: Int) {
        percent = slice.value / total * 100.0
        percentText = "\(SVGNumber.text(percent, places: .zero))%"
        middleAngle = (slice.startAngle + slice.endAngle) / 2.0
        span = slice.span
        mayHaveNameOutside = sliceCount < Self.sliceCountWithoutNames
    }

    /// Whether the slice is on the right half of the pie.
    var isOnTheRight: Bool { cos(middleAngle) >= 0.0 }

    /// Whether the slice is too small for its percentage and has its name beside the pie
    /// instead.
    func hasNameOutside(radius: Float, theme: Theme) -> Bool {
        guard mayHaveNameOutside else { return false }
        let width = LayoutText.lineWidth(
            percentText, fontSize: theme.pieSectionTextSize, theme: theme
        )
        return radius * span < width * 1.35 || span < 0.4
    }

    /// The point at `distance` from `center` in the direction `angle`.
    static func point(at distance: Float, from center: LayoutPoint, angle: Float) -> LayoutPoint {
        LayoutPoint(x: center.x + distance * cos(angle), y: center.y + distance * sin(angle))
    }
}
