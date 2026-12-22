// LabelKindRules.swift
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

/// The distances and weights that depend on the diagram kind.
extension LabelPlacement {
    /// Space kept free around a node when a centre label is placed.
    static func centerLabelNodeObstaclePad(
        kind: DiagramKind, fontSize: Float, padding: EdgeLabelPadding
    ) -> Float {
        switch kind {
        case .flowchart:
            let clearance = Float.maximum(padding.x, padding.y + flowchartLabelClearancePad)
            return Float.maximum(fontSize * 0.55, clearance)
        case .state:
            // State labels often sit in narrow corridors between states. A large
            // distance to the nodes would push them far away from their own edges.
            return Float.maximum(Float.maximum(fontSize * 0.22, padding.y), 2)
        case .class:
            return Float.maximum(Float.maximum(fontSize * 0.28, padding.y), 2.2)
        default:
            return Float.maximum(fontSize * 0.45, Float.maximum(padding.x, padding.y))
        }
    }

    /// Distance at which the centre of a label is as close to its edge as wanted.
    static func edgeTargetDistance(kind: DiagramKind, box: LabelBox) -> Float {
        switch kind {
        case .flowchart:
            // Close enough to belong to the edge, far enough not to touch it.
            return Float.maximum(box.height * 0.52 + box.padding.y * 0.65 + 0.4, 4.8)
        default:
            return Float.maximum(box.height * 0.65 + box.padding.y, 6)
        }
    }

    /// Weight of the distance to the edge. It counts less the more the place is
    /// contested, so that a label can move away from a crowded spot.
    static func edgeDistanceWeight(kind: DiagramKind, overlapPressure: Float) -> Float {
        let base: Float
        switch kind {
        case .flowchart: base = 0.72
        case .state: base = 0.38
        case .class: base = 0.24
        default: base = 0.16
        }
        if overlapPressure <= 0.025 { return base }
        let isModerate = overlapPressure <= 0.10
        switch kind {
        case .flowchart: return base * (isModerate ? 0.92 : 0.68)
        case .state: return base * (isModerate ? 0.80 : 0.55)
        default: return base * (isModerate ? 0.55 : 0.2)
        }
    }

    /// Small cost of a place away from the anchor, in steps along and across the
    /// edge. It makes the nearer of two equal places win.
    static func sweepBias(kind: DiagramKind, tangentStep: Float, normalStep: Float) -> Float {
        let isFlowchart = kind == .flowchart
        let normalWeight: Float = isFlowchart ? 0.018 : 0.010
        let tangentWeight: Float = isFlowchart ? 0.004 : 0.003
        return abs(normalStep) * normalWeight + abs(tangentStep) * tangentWeight
    }

    static func flowchartOwnGapAllowed(_ gap: Float, maxGap: Float) -> Bool {
        gap.isFinite && gap >= OwnEdgeGap.targetFlowchart * 0.5 && gap <= maxGap
    }

    /// Distances between a centre label and its own edge.
    struct GapLimits: Equatable {
        var target: Float
        /// Above this the distance costs more.
        var softMax: Float
        /// Above this a place is taken only when there is no other.
        var hardMax: Float
    }

    static func centerLabelGapLimits(kind: DiagramKind) -> GapLimits {
        switch kind {
        case .flowchart:
            return GapLimits(
                target: OwnEdgeGap.targetFlowchart,
                softMax: OwnEdgeGap.softMaxFlowchart,
                hardMax: OwnEdgeGap.hardMaxFlowchart
            )
        case .state: return GapLimits(target: 1.7, softMax: 4.8, hardMax: OwnEdgeGap.hardMaxState)
        case .class: return GapLimits(target: 1.6, softMax: 4.6, hardMax: OwnEdgeGap.hardMaxClass)
        default: return GapLimits(target: 1.5, softMax: 5, hardMax: OwnEdgeGap.hardMaxDefault)
        }
    }

    static func centerLabelGapPenalty(_ gap: Float, limits: GapLimits) -> Float {
        guard gap.isFinite else { return 120 }
        let target = Float.maximum(limits.target, 1e-3)
        var penalty: Float = 0
        if gap <= OwnEdgeGap.touch { penalty += 28 }
        let deviation = (gap - target) / target
        penalty += deviation * deviation * 0.8
        if gap > limits.softMax {
            let over = gap - limits.softMax
            penalty += over * over * 2
        }
        if gap > limits.hardMax {
            penalty += (gap - limits.hardMax) * 10
        }
        return penalty
    }

    /// Largest distance between a label and its edge in the finished picture, or
    /// `nil` when it is not enforced.
    static func centerLabelAttachmentCap(kind: DiagramKind) -> Float? {
        switch kind {
        case .flowchart: return nil
        case .class: return 10
        case .state: return 11
        default: return 12
        }
    }
}
