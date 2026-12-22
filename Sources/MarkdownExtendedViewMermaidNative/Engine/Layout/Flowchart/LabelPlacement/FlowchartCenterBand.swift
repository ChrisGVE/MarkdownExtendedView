// FlowchartCenterBand.swift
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

extension LabelPlacement {
    /// Distances between the centre of a flowchart label and its edge.
    struct CenterBand: Equatable {
        /// The distance wanted.
        var target: Float
        /// Above this the distance costs more.
        var softMax: Float
        /// Above this a place is taken only when there is no other.
        var hardMax: Float
    }

    /// The band for a label beside a horizontal segment.
    static func flowchartCenterDistanceLimits(_ box: LabelBox) -> CenterBand {
        let target = Float.maximum(edgeTargetDistance(kind: .flowchart, box: box), 2)
        let softMax = target + clamp(box.height * 0.18 + box.padding.y * 0.5 + 1.8, 3, 6)
        let hardMax = softMax + clamp(box.height * 0.26 + box.padding.y * 0.8 + 3.2, 5, 10)
        return CenterBand(target: target, softMax: softMax, hardMax: hardMax)
    }

    /// The band for a label at `center`. It lies farther out where the label sticks out
    /// more across the nearest segment, as a wide label does beside a vertical one.
    static func flowchartPoseCenterBand(
        _ path: [LayoutPoint], _ center: LayoutPoint, _ box: LabelBox
    ) -> CenterBand {
        let base = flowchartCenterDistanceLimits(box)
        let softDelta = Float.maximum(base.softMax - base.target, 0)
        let hardDelta = Float.maximum(base.hardMax - base.softMax, 0)
        let target = flowchartPoseCenterTarget(path, center, box) ?? base.target
        let softMax = target + softDelta
        return CenterBand(target: target, softMax: softMax, hardMax: softMax + hardDelta)
    }

    private static func flowchartPoseCenterTarget(
        _ path: [LayoutPoint], _ center: LayoutPoint, _ box: LabelBox
    ) -> Float? {
        guard let tangent = edgeNearestSegmentTangent(path, center) else { return nil }
        let extent = box.extent(alongX: -tangent.y, y: tangent.x)
        let bonus = Float.maximum(extent - box.halfHeight, 0) * 0.45
        return edgeTargetDistance(kind: .flowchart, box: box) + bonus
    }
}
