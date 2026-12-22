// LabelPenalties.swift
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
    /// What the places of one label are judged against.
    struct LabelPenaltyContext {
        let kind: DiagramKind
        /// Nodes and subgraph titles, followed by the labels placed so far.
        let occupied: ObstacleGrid
        /// How many entries of `occupied` are not labels.
        let nodeObstacleCount: Int
        let edgeObstacles: EdgeObstacles
        /// The edge that the label belongs to.
        let edgeIndex: Int
        let ownPath: [LayoutPoint]
        let bounds: Bounds?
    }

    /// The cost of placing a label at `rect`: first what it covers and how badly it
    /// is placed beside its own edge, relative to its area, then the distance from
    /// `anchor`, relative to its size.
    static func labelPenalties(
        _ rect: LayoutRect, anchorX: Float, anchorY: Float, box: LabelBox,
        in context: LabelPenaltyContext
    ) -> LabelCost {
        let area = box.area
        var overlap: Float = 0
        addOccupiedOverlap(to: &overlap, rect, in: context)
        addForeignEdgeOverlap(to: &overlap, rect, area: area, in: context)
        if let bounds = context.bounds {
            overlap += outsideArea(rect, bounds) * Weight.outside
        }

        var ownEdgeRect = rect
        if context.kind == .state {
            // A state label is measured from its text, not from its padding.
            let padX = Float.maximum(rect.width - box.width, 0) * 0.5
            let padY = Float.maximum(rect.height - box.height, 0) * 0.5
            ownEdgeRect = LayoutRect(
                x: rect.x + padX, y: rect.y + padY, width: box.width, height: box.height
            )
        }
        let gap = polylineRectDistance(context.ownPath, ownEdgeRect)
        if gap.isFinite {
            addOwnEdgePenalty(to: &overlap, gap: gap, area: area, kind: context.kind)
        }

        let dx = (rect.x + rect.width * 0.5) - anchorX
        let dy = (rect.y + rect.height * 0.5) - anchorY
        let distance = (dx * dx + dy * dy).squareRoot()
        return LabelCost(primary: overlap / area, secondary: distance / box.span)
    }

    private static func addOccupiedOverlap(
        to total: inout Float, _ rect: LayoutRect, in context: LabelPenaltyContext
    ) {
        let isFlowchart = context.kind == .flowchart
        let nodeWeight = isFlowchart ? Weight.nodeOverlapFlowchart : Weight.nodeOverlap
        let labelWeight = isFlowchart ? Weight.labelOverlapFlowchart : Weight.labelOverlap
        let nodeCount = context.nodeObstacleCount
        var sum = total
        context.occupied.forEachIndex(near: rect) { index in
            let overlap = overlapArea(rect, context.occupied.rects[index])
            if overlap > 0 {
                sum += overlap * (index < nodeCount ? nodeWeight : labelWeight)
            }
        }
        total = sum
    }

    private static func addForeignEdgeOverlap(
        to total: inout Float, _ rect: LayoutRect, area: Float, in context: LabelPenaltyContext
    ) {
        let isFlowchart = context.kind == .flowchart
        let weight = isFlowchart ? Weight.edgeOverlapFlowchart : Weight.edgeOverlap
        let obstacles = context.edgeObstacles
        let edgeIndex = context.edgeIndex
        var sum = total
        var covered: Float = 0
        obstacles.grid.forEachIndex(near: rect) { index in
            if obstacles.owners[index] == edgeIndex { return }
            let overlap = overlapArea(rect, obstacles.grid.rects[index])
            sum += overlap * weight
            if overlap > 0 { covered += overlap }
        }
        if isFlowchart {
            sum += covered * Weight.foreignEdgeOverlapFlowchart
            if covered > 0 { sum += area * Weight.foreignEdgeTouchFlowchart }
        }
        total = sum
    }

    /// Weights of the distance `gap` between a label and its own edge.
    private struct OwnEdgeWeights {
        let target: Float
        let under: Float
        let over: Float
        let touch: Float

        init(kind: DiagramKind) {
            switch kind {
            case .flowchart:
                (target, under, over, touch) = (OwnEdgeGap.targetFlowchart, 1.6, 0.65, 1.25)
            case .class:
                (target, under, over, touch) = (0.35, 0.08, 0.18, 0.02)
            default:
                (target, under, over, touch) = (1.2, 0.7, 0.06, 0.25)
            }
        }
    }

    private static func addOwnEdgePenalty(
        to total: inout Float, gap: Float, area: Float, kind: DiagramKind
    ) {
        let weights = OwnEdgeWeights(kind: kind)
        if gap < weights.target {
            let shortage = (weights.target - gap) / Float.maximum(weights.target, 1e-3)
            total += area * (shortage * shortage * weights.under)
        }
        if gap > weights.target {
            let excess = (gap - weights.target) / Float.maximum(weights.target, 1e-3)
            total += area * (excess * excess * weights.over)
        }
        if kind == .flowchart && gap > OwnEdgeGap.softMaxFlowchart {
            let over = gap - OwnEdgeGap.softMaxFlowchart
            total += area * (over * over * Weight.softMaxGapFlowchart)
        }
        if kind == .flowchart && gap > OwnEdgeGap.hardMaxFlowchart {
            let over = gap - OwnEdgeGap.hardMaxFlowchart
            total += area * (over * Weight.hardMaxGapFlowchart)
        }
        if gap <= OwnEdgeGap.touch {
            total += area * weights.touch
        }
    }
}
