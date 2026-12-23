// CenterLabelSearch.swift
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
    /// Give every label that is not locked a place, one label after the other.
    static func placeCenterLabels(
        _ labels: inout CenterLabels, locked: [Bool], around obstacles: CenterLabelObstacles,
        fontSize: Float, bundleFractions: [Float?]
    ) throws {
        var occupied = ObstacleGrid(obstacles.nodes.rects)
        for index in labels.boxes.indices where locked[index] {
            guard let (box, center) = labels.placed(index) else { continue }
            occupied.append(box.obstacleRect(at: center, kind: obstacles.kind))
        }
        for index in placementOrder(of: labels, locked: locked) {
            try Task.checkCancellation()
            guard let box = labels.boxes[index] else { continue }
            let center = findCenter(
                for: box, fontSize: fontSize,
                in: labels.penaltyContext(for: index, occupied: occupied, around: obstacles),
                seededAt: labels.centers[index], bundleFraction: bundleFractions[index]
            )
            occupied.append(box.obstacleRect(at: center, kind: obstacles.kind))
            labels.centers[index] = center
        }
    }

    /// The labels that are hardest to place come first: those the router has
    /// reserved a place for, then larger ones, then those on shorter edges.
    private static func placementOrder(of labels: CenterLabels, locked: [Bool]) -> [Int] {
        struct Item {
            let index: Int
            let isSeeded: Bool
            let area: Float
            let length: Float
        }
        let items: [Item] = labels.boxes.indices.compactMap { index in
            guard let box = labels.boxes[index], !locked[index] else { return nil }
            return Item(
                index: index, isSeeded: labels.centers[index] != nil,
                area: box.width * box.height, length: labels.paths[index].length
            )
        }
        return items.sorted { a, b in
            if a.isSeeded != b.isSeeded { return a.isSeeded }
            if abs(a.area - b.area) > 1e-3 { return a.area > b.area }
            if a.length < b.length { return true }
            if b.length < a.length { return false }
            return a.index < b.index
        }.map(\.index)
    }

    private static func findCenter(
        for box: LabelBox, fontSize: Float, in context: LabelPenaltyContext,
        seededAt seed: LayoutPoint?, bundleFraction: Float?
    ) -> LayoutPoint {
        let anchors = searchAnchors(
            on: context.ownPath.points, near: seed, bundleFraction: bundleFraction,
            terminalSegments: context.kind == .flowchart
        )
        let steps = CenterLabelSteps.steps(for: context.kind)
        var search = CenterLabelSearch(box: box, fontSize: fontSize, context: context, steps: steps)
        if let first = anchors.first {
            search.bestCenter = LayoutPoint(x: first.x, y: first.y)
        }
        search.run(anchors, sweep: steps.near)
        if search.bestCost.primary > labelOverlapWideThreshold {
            search.run(anchors, sweep: steps.wide)
        }
        return box.clamped(search.bestCenter, to: context.bounds)
    }

    /// The search for the best place of one label.
    private struct CenterLabelSearch {
        private let box: LabelBox
        private let context: LabelPenaltyContext
        private let steps: CenterLabelSteps
        private let stepNormalPad: Float
        private let stepTangentPad: Float
        private let edgeTarget: Float
        private let maxOwnGap: Float
        var bestCenter = LayoutPoint(x: 0, y: 0)
        private(set) var bestCost = LabelCost.unplaced

        init(box: LabelBox, fontSize: Float, context: LabelPenaltyContext, steps: CenterLabelSteps) {
            self.box = box
            self.context = context
            self.steps = steps
            stepNormalPad = Float.maximum(fontSize * 0.22, box.padding.y)
            stepTangentPad = Float.maximum(fontSize * 0.28, box.padding.x)
            edgeTarget = edgeTargetDistance(kind: context.kind, box: box)
            maxOwnGap = centerLabelGapLimits(kind: context.kind).hardMax
        }

        /// Try the places around all `anchors`. When every one of them is too far from
        /// the edge, try them again without that limit.
        mutating func run(_ anchors: [PathAnchor], sweep: CenterLabelSteps.Sweep) {
            var foundPlace = false
            for anchor in anchors where evaluate(anchor, sweep, limitGap: true) {
                foundPlace = true
            }
            if foundPlace { return }
            for anchor in anchors {
                _ = evaluate(anchor, sweep, limitGap: false)
            }
        }

        /// Try the places around `anchor`, and tell whether any was close enough to the
        /// edge to be judged.
        private mutating func evaluate(
            _ anchor: PathAnchor, _ sweep: CenterLabelSteps.Sweep, limitGap: Bool
        ) -> Bool {
            let normalX = -anchor.directionY
            let normalY = anchor.directionX
            let stepNormal = (abs(normalX) > abs(normalY)
                ? box.width + box.padding.x : box.height + box.padding.y) + stepNormalPad
            let stepTangent = (abs(anchor.directionX) > abs(anchor.directionY)
                ? box.width + box.padding.x : box.height + box.padding.y) + stepTangentPad
            let extent = box.extent(alongX: normalX, y: normalY)
            var evaluated = false

            for tangent in steps.bandTangents {
                let baseX = anchor.x + anchor.directionX * stepTangent * tangent
                let baseY = anchor.y + anchor.directionY * stepTangent * tangent
                for gap in steps.gaps {
                    let offset = extent + gap
                    let normal = offset / Float.maximum(stepNormal, 1)
                    let after = LayoutPoint(
                        x: baseX + normalX * offset, y: baseY + normalY * offset
                    )
                    let before = LayoutPoint(
                        x: baseX - normalX * offset, y: baseY - normalY * offset
                    )
                    let bias = sweepBias(kind: context.kind, tangentStep: tangent, normalStep: normal)
                    if score(after, anchor, bias: bias, limitGap: limitGap) { evaluated = true }
                    if score(before, anchor, bias: bias, limitGap: limitGap) { evaluated = true }
                }
            }
            for tangent in sweep.tangents {
                let baseX = anchor.x + anchor.directionX * stepTangent * tangent
                let baseY = anchor.y + anchor.directionY * stepTangent * tangent
                for normal in sweep.normals {
                    let center = LayoutPoint(
                        x: baseX + normalX * stepNormal * normal,
                        y: baseY + normalY * stepNormal * normal
                    )
                    let bias = sweepBias(kind: context.kind, tangentStep: tangent, normalStep: normal)
                    if score(center, anchor, bias: bias, limitGap: limitGap) { evaluated = true }
                }
            }
            return evaluated
        }

        /// Keep the place `position` if it is the best so far. Returns whether it was
        /// judged at all.
        private mutating func score(
            _ position: LayoutPoint, _ anchor: PathAnchor, bias: Float, limitGap: Bool
        ) -> Bool {
            let center = box.clamped(position, to: context.bounds)
            let rect = box.rect(at: center)
            let gap = context.ownPath.distance(to: rect)
            if limitGap {
                if context.kind == .flowchart {
                    if !flowchartOwnGapAllowed(gap, maxGap: maxOwnGap) { return false }
                } else if gap.isFinite && gap > maxOwnGap {
                    return false
                }
            }
            let limit = CostLimit(best: bestCost.primary, surcharge: bias)
            let penalty = labelPenalty(rect, gap: gap, box: box, in: context, limit: limit)
            if limit.isExceeded(by: penalty) { return true }
            var cost = LabelCost(
                primary: penalty,
                secondary: anchorDistance(of: rect, anchorX: anchor.x, anchorY: anchor.y, box: box)
            )
            let distance = context.ownPath.distance(to: center)
            let weight = edgeDistanceWeight(kind: context.kind, overlapPressure: cost.primary)
            let distancePenalty =
                (Float.maximum(distance - edgeTarget, 0) / edgeTarget) * weight
            cost.primary = cost.primary + distancePenalty + bias
            if cost.isBetter(than: bestCost) {
                bestCost = cost
                bestCenter = center
            }
            return true
        }
    }
}
