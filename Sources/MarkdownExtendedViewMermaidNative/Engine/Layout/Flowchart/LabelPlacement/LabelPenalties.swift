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
    ///
    /// A class, because each use of a structure with so many lists would count references
    /// to all of them, which takes longer than some of the questions.
    final class LabelPenaltyContext {
        let kind: DiagramKind
        /// Nodes and subgraph titles, followed by the labels placed so far.
        let occupied: ObstacleGrid
        /// How many entries of `occupied` are not labels.
        let nodeObstacleCount: Int
        let edgeObstacles: EdgeObstacles
        /// The edge that the label belongs to.
        let edgeIndex: Int
        let ownPath: PathOutline
        let bounds: Bounds?
        /// An entry of `occupied` that does not count: the label itself.
        let ignoredIndex: Int?

        init(
            kind: DiagramKind, occupied: ObstacleGrid, nodeObstacleCount: Int,
            edgeObstacles: EdgeObstacles, edgeIndex: Int, ownPath: PathOutline, bounds: Bounds?,
            ignoredIndex: Int? = nil
        ) {
            self.kind = kind
            self.occupied = occupied
            self.nodeObstacleCount = nodeObstacleCount
            self.edgeObstacles = edgeObstacles
            self.edgeIndex = edgeIndex
            self.ownPath = ownPath
            self.bounds = bounds
            self.ignoredIndex = ignoredIndex
        }
    }

    /// The cost of placing a label at `rect`: first what it covers and how badly it
    /// is placed beside its own edge, relative to its area, then the distance from
    /// `anchor`, relative to its size.
    static func labelPenalties(
        _ rect: LayoutRect, anchorX: Float, anchorY: Float, box: LabelBox,
        in context: LabelPenaltyContext
    ) -> LabelCost {
        LabelCost(
            primary: labelPenalty(rect, box: box, in: context),
            secondary: anchorDistance(of: rect, anchorX: anchorX, anchorY: anchorY, box: box)
        )
    }

    /// The distance of a label at `rect` from its anchor, relative to its size.
    static func anchorDistance(
        of rect: LayoutRect, anchorX: Float, anchorY: Float, box: LabelBox
    ) -> Float {
        let dx = (rect.x + rect.width * 0.5) - anchorX
        let dy = (rect.y + rect.height * 0.5) - anchorY
        return (dx * dx + dy * dy).squareRoot() / box.span
    }

    /// The primary cost of placing a label at `rect`. When that exceeds `limit`, the
    /// result can be too low, but it exceeds `limit` as well.
    ///
    /// `gap` is the distance between `rect` and the own edge, if it is known.
    static func labelPenalty(
        _ rect: LayoutRect, gap: Float? = nil, box: LabelBox, in context: LabelPenaltyContext,
        limit: CostLimit = .none
    ) -> Float {
        let area = box.area
        let ownGap = ownEdgeGap(rect, known: gap, box: box, in: context)
        let outside = outsidePenalty(rect, in: context)
        func penalty(_ overlap: Float) -> Float {
            var total = overlap + outside
            if ownGap.isFinite {
                addOwnEdgePenalty(to: &total, gap: ownGap, area: area, kind: context.kind)
            }
            return total / area
        }
        func isExceeded(by overlap: Float) -> Bool { limit.isExceeded(by: penalty(overlap)) }

        var overlap: Float = 0
        if !isExceeded(by: overlap),
           addOccupiedOverlap(to: &overlap, rect, in: context, isExceeded: isExceeded) {
            _ = addForeignEdgeOverlap(
                to: &overlap, rect, area: area, in: context, isExceeded: isExceeded
            )
        }
        return penalty(overlap)
    }

    private static func outsidePenalty(_ rect: LayoutRect, in context: LabelPenaltyContext) -> Float {
        context.bounds.map { outsideArea(rect, $0) * Weight.outside } ?? 0
    }

    /// Distance between a label at `rect` and its own edge.
    private static func ownEdgeGap(
        _ rect: LayoutRect, known: Float?, box: LabelBox, in context: LabelPenaltyContext
    ) -> Float {
        guard context.kind == .state else { return known ?? context.ownPath.distance(to: rect) }
        // A state label is measured from its text, not from its padding.
        let padX = Float.maximum(rect.width - box.width, 0) * 0.5
        let padY = Float.maximum(rect.height - box.height, 0) * 0.5
        return context.ownPath.distance(
            to: LayoutRect(x: rect.x + padX, y: rect.y + padY, width: box.width, height: box.height)
        )
    }

    /// Returns `false` when `isExceeded` holds for `total`, which can then be too low.
    private static func addOccupiedOverlap(
        to total: inout Float, _ rect: LayoutRect, in context: LabelPenaltyContext,
        isExceeded: (Float) -> Bool
    ) -> Bool {
        let isFlowchart = context.kind == .flowchart
        let nodeWeight = isFlowchart ? Weight.nodeOverlapFlowchart : Weight.nodeOverlap
        let labelWeight = isFlowchart ? Weight.labelOverlapFlowchart : Weight.labelOverlap
        let nodeCount = context.nodeObstacleCount
        let ignoredIndex = context.ignoredIndex
        return addOverlap(to: &total, rect, with: context.occupied, isExceeded: isExceeded) { index in
            if index == ignoredIndex { return nil }
            return index < nodeCount ? nodeWeight : labelWeight
        } != nil
    }

    /// The same for the edges of others.
    private static func addForeignEdgeOverlap(
        to total: inout Float, _ rect: LayoutRect, area: Float, in context: LabelPenaltyContext,
        isExceeded: (Float) -> Bool
    ) -> Bool {
        let isFlowchart = context.kind == .flowchart
        let weight = isFlowchart ? Weight.edgeOverlapFlowchart : Weight.edgeOverlap
        let touch = isFlowchart ? area * Weight.foreignEdgeTouchFlowchart : 0
        let owners = context.edgeObstacles.owners
        let edgeIndex = context.edgeIndex
        guard let covered = addOverlap(
            to: &total, rect, with: context.edgeObstacles.grid, surcharge: touch,
            isExceeded: isExceeded, weight: { owners[$0] == edgeIndex ? nil : weight }
        ) else { return false }
        if isFlowchart {
            total += covered * Weight.foreignEdgeOverlapFlowchart
            if covered > 0 { total += touch }
        }
        return true
    }

    /// Add to `total` what `rect` covers of the rectangles in `obstacles`, each with its
    /// `weight`; those without one do not count. Returns the area covered.
    ///
    /// When the cost is too high as soon as something is covered, `total` can become too
    /// low, but `isExceeded` holds for it, and the result is `nil`. `surcharge` is what
    /// the caller is going to add if anything is covered.
    @inline(__always)
    private static func addOverlap(
        to total: inout Float, _ rect: LayoutRect, with obstacles: ObstacleGrid,
        surcharge: Float = 0, isExceeded: (Float) -> Bool, weight: (Int) -> Float?
    ) -> Float? {
        // While they are searched, the overlaps are summed in the order in which they are
        // found. That sum rounds differently from the one in the right order, but by far
        // less than the hundredth taken off.
        var sum = total + surcharge
        var count = 0
        var exactTotal = total
        var covered: Float = 0
        let isComplete = obstacles.forEachIndex(near: rect, within: 0) { index in
            guard let weight = weight(index) else { return .skip }
            let overlap = overlapArea(rect, obstacles.rects[index])
            guard overlap > 0 else { return .skip }
            sum += overlap * weight
            count += 1
            return count < 1000 && isExceeded(sum * 0.99) ? .stop : .take
        } _: { index in
            let overlap = overlapArea(rect, obstacles.rects[index])
            exactTotal += overlap * (weight(index) ?? 0)
            covered += overlap
        }
        if !isComplete {
            total = sum * 0.99
            return nil
        }
        total = exactTotal
        return covered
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

extension LabelPlacement.LabelPenaltyContext {
    convenience init(
        kind: DiagramKind, occupied: LabelPlacement.ObstacleGrid, nodeObstacleCount: Int,
        edgeObstacles: LabelPlacement.EdgeObstacles, edgeIndex: Int, ownPath: [LayoutPoint],
        bounds: LabelPlacement.Bounds?
    ) {
        self.init(
            kind: kind, occupied: occupied, nodeObstacleCount: nodeObstacleCount,
            edgeObstacles: edgeObstacles, edgeIndex: edgeIndex,
            ownPath: LabelPlacement.PathOutline(ownPath), bounds: bounds
        )
    }
}
