// SequenceLabelPlace.swift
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

/// Where the label of a message stands: in the middle of its path or at one end.
enum SequenceLabelPlace {
    case center
    case endpoint

    /// The area of a label around its centre, with the space it needs.
    func area(of label: TextBlock, at center: LayoutPoint) -> LayoutRect {
        let (padX, padY) = padding
        return LayoutRect(
            x: center.x - label.width / 2 - padX, y: center.y - label.height / 2 - padY,
            width: label.width + padX * 2, height: label.height + padY * 2
        )
    }

    var padding: (x: Float, y: Float) {
        switch self {
        case .center: return (3, 2)
        case .endpoint: return (2.5, 1.5)
        }
    }

    /// What it costs a label to be away from where it belongs, per unit of distance.
    var distanceWeight: Float {
        switch self {
        case .center: return 0.018
        case .endpoint: return 0.025
        }
    }

    /// What a gap between the label and its own path costs: much when they touch, and
    /// ever more as the label moves away.
    func gapPenalty(_ gap: Float, labelHeight: Float) -> Float {
        switch self {
        case .center: return Self.centerGapPenalty(gap, labelHeight: labelHeight)
        case .endpoint: return Self.endpointGapPenalty(gap)
        }
    }

    // MARK: Middle of the path

    static let centerGapMin: Float = 1.8
    static let centerGapMax: Float = 7

    /// The best gap for a label in the middle, and one at which it seems to touch.
    static func centerGapProfile(labelHeight: Float) -> (target: Float, tooClose: Float) {
        let height = Float.maximum(labelHeight, 1)
        return (
            LabelPlacement.clamp(height * 0.16, 2.8, 4.8),
            LabelPlacement.clamp(height * 0.10, 1.2, 2.6)
        )
    }

    private static func centerGapPenalty(_ gap: Float, labelHeight: Float) -> Float {
        let (target, tooClose) = centerGapProfile(labelHeight: labelHeight)
        if !gap.isFinite { return 150 }
        if gap <= tooClose { return 140 + Float.maximum(tooClose - gap, 0) * 28 }
        if gap < centerGapMin {
            let delta = (centerGapMin - gap) / centerGapMin
            return delta * delta * 22
        }
        if gap <= centerGapMax {
            let delta = (gap - target) / Float.maximum(target, 1e-3)
            return delta * delta * 0.85
        }
        let far = gap - centerGapMax
        let penalty = far * far * 1.7 + far * 0.35
        return gap > 10.5 ? penalty + (gap - 10.5) * 0.7 : penalty
    }

    // MARK: End of the path

    private static func endpointGapPenalty(_ gap: Float) -> Float {
        if gap <= 0.5 { return 120 + Float.maximum(0.5 - gap, 0) * 30 }
        if gap < 1 {
            let delta = 1 - gap
            return delta * delta * 14
        }
        if gap <= 6 {
            let delta = (gap - 2.5) / 2.5
            return delta * delta * 0.9
        }
        let far = gap - 6
        let penalty = far * far * 2.4 + far * 0.4
        return gap > 10 ? penalty + (gap - 10) * 0.9 : penalty
    }
}
