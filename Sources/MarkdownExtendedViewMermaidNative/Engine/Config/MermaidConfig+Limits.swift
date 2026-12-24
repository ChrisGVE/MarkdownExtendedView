// MermaidConfig+Limits.swift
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

/// Bounds on the numbers that decide how much work a layout is.
///
/// A diagram sets them in its `%%{init}%%` directive, and a value typed by mistake
/// or in bad faith could keep the layout busy for minutes. A value outside its range
/// becomes the nearest one inside, so the diagram still draws.
extension MermaidConfig {
    /// Sweeps that sort the nodes of the ranks. Crossings do not decrease any more
    /// long before this number, while the time still grows with it.
    static let orderPassesRange = 0...50

    /// Font sizes. Larger ones make the boxes, and with them the grid on which edges
    /// are routed, too large to search in reasonable time.
    static let fontSizeRange: ClosedRange<Float> = 0...96

    /// Spacings between nodes and between ranks, and the settings that place the
    /// ends of edges. Any distance in use is far below this. Much larger ones exceed
    /// the precision of the coordinates.
    static let distanceRange: ClosedRange<Float> = -1_000_000...1_000_000

    /// Width divided by height of the picture. The other side of the picture is computed
    /// with it, and has no finite size any more around 1e-36 and 1e36. Everything in this
    /// range draws. Its lower end is the smallest ratio that the document, which states it
    /// with six decimals, can still tell from 0.
    static let aspectRatioRange: ClosedRange<Float> = 1e-6...1e6

    /// Bring the numbers that a diagram can set into their ranges.
    mutating func clampToLimits() {
        theme.fontSize = theme.fontSize.clamped(to: Self.fontSizeRange)
        layout.flowchart.orderPasses = min(
            max(layout.flowchart.orderPasses, Self.orderPassesRange.lowerBound),
            Self.orderPassesRange.upperBound
        )
        // A ratio of 0 and an infinite one stand for no ratio at all.
        if let ratio = layout.preferredAspectRatio, ratio.isFinite, ratio > 0 {
            layout.preferredAspectRatio = ratio.clamped(to: Self.aspectRatioRange)
        }
        let distances: [WritableKeyPath<LayoutConfig, Float>] = [
            \.nodeSpacing, \.rankSpacing,
            \.flowchart.portPadRatio, \.flowchart.portPadMin, \.flowchart.portPadMax,
            \.flowchart.portSideBias,
        ]
        for distance in distances {
            layout[keyPath: distance] = layout[keyPath: distance].clamped(to: Self.distanceRange)
        }
    }
}

private extension Float {
    func clamped(to range: ClosedRange<Float>) -> Float {
        Float.minimum(Float.maximum(self, range.lowerBound), range.upperBound)
    }
}
