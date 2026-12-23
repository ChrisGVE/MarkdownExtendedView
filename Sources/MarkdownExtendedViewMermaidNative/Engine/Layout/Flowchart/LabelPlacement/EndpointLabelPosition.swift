// EndpointLabelPosition.swift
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
    /// One end of a path: the point, and the direction from it into the path.
    private struct PathEnd {
        let point: LayoutPoint
        let directionX: Float
        let directionY: Float

        /// `nil` when the path has no direction at that end.
        init?(_ path: [LayoutPoint], atStart: Bool) {
            guard path.count >= 2 else { return nil }
            point = atStart ? path[0] : path[path.count - 1]
            let neighbour = atStart ? path[1] : path[path.count - 2]
            let dx = neighbour.x - point.x
            let dy = neighbour.y - point.y
            let length = (dx * dx + dy * dy).squareRoot()
            if length <= Float.ulpOfOne { return nil }
            directionX = dx / length
            directionY = dy / length
        }
    }

    /// Where a label at one end of `edge` goes when nothing is in its way, or `nil` when
    /// the path is too short to have a direction there.
    static func edgeEndpointLabelPosition(
        of edge: EdgeLayout, atStart: Bool, offset: Float
    ) -> LayoutPoint? {
        guard let end = PathEnd(edge.points, atStart: atStart) else { return nil }
        let baseX = end.point.x + end.directionX * offset * 1.4
        let baseY = end.point.y + end.directionY * offset * 1.4
        return LayoutPoint(
            x: baseX - end.directionY * offset, y: baseY + end.directionX * offset
        )
    }

    /// The best place for a label at one end of the path in `context`, or `nil` when the
    /// path is too short to have a direction there.
    static func edgeEndpointLabelPositionWithAvoid(
        of box: LabelBox, atStart: Bool, offset: Float, in context: LabelPenaltyContext
    ) -> LayoutPoint? {
        guard let end = PathEnd(context.ownPath.points, atStart: atStart) else { return nil }
        let steps = EndpointLabelSteps.steps(for: context.kind)
        let anchorX = end.point.x + end.directionX * offset * steps.anchorDistance
        let anchorY = end.point.y + end.directionY * offset * steps.anchorDistance
        var best = LayoutPoint(x: anchorX, y: anchorY)
        var bestCost = LabelCost.unplaced
        for along in steps.along {
            let baseX = end.point.x + end.directionX * offset * (1.4 + along)
            let baseY = end.point.y + end.directionY * offset * (1.4 + along)
            for across in steps.across {
                let center = LayoutPoint(
                    x: baseX + -end.directionY * offset * across,
                    y: baseY + end.directionX * offset * across
                )
                var cost = labelPenalties(
                    box.rect(at: center), anchorX: anchorX, anchorY: anchorY, box: box,
                    in: context
                )
                cost.primary += steps.driftPenalty(at: center, from: end, offset: offset, box: box)
                if cost.isBetter(than: bestCost) {
                    bestCost = cost
                    best = center
                }
            }
        }
        return box.clamped(best, to: context.bounds)
    }

    /// The places tried for a label at the end of an edge, in multiples of the offset.
    private struct EndpointLabelSteps {
        /// Distance of the ideal place from the end of the edge.
        let anchorDistance: Float
        let along: [Float]
        let across: [Float]
        /// Up to this distance along the edge a place costs nothing extra.
        let softMax: Float
        let underWeight: Float
        let overWeight: Float

        static func steps(for kind: DiagramKind) -> EndpointLabelSteps {
            switch kind {
            case .class:
                return EndpointLabelSteps(
                    anchorDistance: 0.55, along: [0.0, 0.15, -0.15, 0.35, -0.35, 0.55, -0.55],
                    across: [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.5, -1.5],
                    softMax: 0.9, underWeight: 0.45, overWeight: 1.2
                )
            case .state:
                return general(anchorDistance: 1, softMax: 1.3, underWeight: 0.28, overWeight: 0.7)
            case .flowchart:
                return general(
                    anchorDistance: 1.4, softMax: 2.6, underWeight: 0.14, overWeight: 0.28
                )
            default:
                return general(
                    anchorDistance: 1, softMax: 1.7, underWeight: 0.22, overWeight: 0.45
                )
            }
        }

        private static func general(
            anchorDistance: Float, softMax: Float, underWeight: Float, overWeight: Float
        ) -> EndpointLabelSteps {
            EndpointLabelSteps(
                anchorDistance: anchorDistance, along: [0.0, 0.8, -0.8, 1.6, -1.6],
                across: [
                    1.0, -1.0, 1.7, -1.7, 2.4, -2.4, 3.2, -3.2, 3.9, -3.9, 4.6, -4.6,
                ],
                softMax: softMax, underWeight: underWeight, overWeight: overWeight
            )
        }

        /// Cost of a place behind the end of the edge or far along it. Without it, labels
        /// drift to the middle of long edges where there is little in their way.
        func driftPenalty(
            at center: LayoutPoint, from end: PathEnd, offset: Float, box: LabelBox
        ) -> Float {
            let along = (center.x - end.point.x) * end.directionX
                + (center.y - end.point.y) * end.directionY
            let under = Float.maximum(0 - along, 0)
            let over = Float.maximum(along - offset * softMax, 0)
            if !(under > 0 || over > 0) { return 0 }
            return (under * under * underWeight + over * over * overWeight)
                / Float.maximum(box.span, 1)
        }
    }
}
