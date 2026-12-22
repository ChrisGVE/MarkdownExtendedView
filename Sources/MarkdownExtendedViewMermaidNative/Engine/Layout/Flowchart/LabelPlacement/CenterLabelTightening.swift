// CenterLabelTightening.swift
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
    /// Move labels that ended up far from their edge closer to it, the farthest ones
    /// first.
    static func tightenCenterLabelGaps(
        _ labels: inout CenterLabels, locked: [Bool], around obstacles: CenterLabelObstacles
    ) throws {
        let limits = centerLabelGapLimits(kind: obstacles.kind)
        let isStateOrClass = obstacles.kind == .state || obstacles.kind == .class
        // The nodes, followed by the labels in their order. A label ignores itself.
        var occupied = ObstacleGrid(obstacles.nodes.rects)
        var slots = [Int?](repeating: nil, count: labels.boxes.count)
        for index in labels.boxes.indices {
            guard let (box, center) = labels.placed(index) else { continue }
            slots[index] = occupied.rects.count
            occupied.append(box.obstacleRect(at: center, kind: obstacles.kind))
        }
        for _ in 0..<(isStateOrClass ? 6 : 4) {
            var moved = false
            for index in labelsByGap(labels, locked: locked, above: limits.target + 0.3) {
                try Task.checkCancellation()
                guard let (box, center) = labels.placed(index), let slot = slots[index] else { continue }
                // The search is not kept: `occupied` would be copied when it changes.
                let better = TighteningSearch(
                    box: box, center: center, limits: limits,
                    context: labels.penaltyContext(
                        for: index, occupied: occupied, ignoring: slot, around: obstacles
                    )
                ).betterCenter()
                if let better {
                    labels.centers[index] = better
                    occupied.replace(at: slot, with: box.obstacleRect(at: better, kind: obstacles.kind))
                    moved = true
                }
            }
            if !moved { break }
        }
    }

    /// The labels that are farther than `minimum` from their edge, farthest first.
    private static func labelsByGap(
        _ labels: CenterLabels, locked: [Bool], above minimum: Float
    ) -> [Int] {
        let far: [(index: Int, gap: Float)] = labels.boxes.indices.compactMap { index in
            guard !locked[index], let (box, center) = labels.placed(index) else { return nil }
            let gap = labels.paths[index].distance(to: box.rect(at: center))
            return gap.isFinite && gap > minimum ? (index, gap) : nil
        }
        return sortedStably(far, descending: true, by: \.gap).map(\.index)
    }

    /// Whether two places are too close for a move from one to the other.
    static func isAlmostSamePlace(_ a: LayoutPoint, _ b: LayoutPoint) -> Bool {
        abs(a.x - b.x) <= minimumMove && abs(a.y - b.y) <= minimumMove
    }

    /// The search for a place closer to the edge for one label.
    private struct TighteningSearch {
        let box: LabelBox
        /// Where the label is.
        let center: LayoutPoint
        let limits: GapLimits
        let context: LabelPenaltyContext

        private struct Place {
            var center: LayoutPoint
            var cost: LabelCost
            var gap: Float
        }

        /// A better place than the present one, or `nil`.
        func betterCenter() -> LayoutPoint? {
            let current = place(at: center)
            let candidates = tightenCandidates()
            var best = current
            for candidate in candidates {
                consider(candidate, against: &best, allowAboveHardMax: false)
            }
            if isAlmostSamePlace(best.center, center) {
                for candidate in candidates {
                    consider(candidate, against: &best, allowAboveHardMax: true)
                }
            }
            if isAlmostSamePlace(best.center, center) { return nil }

            let gapImproved = best.gap + 0.05 < current.gap
            let needsTightening = current.gap > limits.softMax + 0.2
            let costImproved = best.cost.isBetter(than: current.cost)
            let isAcceptable = gapImproved && best.cost.primary <= current.cost.primary + 0.35
            guard (costImproved && (gapImproved || needsTightening)) || isAcceptable else {
                return nil
            }
            return best.center
        }

        private func place(at center: LayoutPoint) -> Place {
            let rect = box.rect(at: center)
            let gap = context.ownPath.distance(to: rect)
            let cost = LabelCost(
                primary: primaryCost(of: rect, gap: gap, limit: .infinity),
                secondary: secondaryCost(of: rect, at: center)
            )
            return Place(center: center, cost: cost, gap: gap)
        }

        /// When the result exceeds `limit`, it can be too low.
        private func primaryCost(of rect: LayoutRect, gap: Float, limit: Float) -> Float {
            let gapPenalty = centerLabelGapPenalty(gap, limits: limits)
            let limit = CostLimit(best: limit, surcharge: gapPenalty)
            return labelPenalty(rect, gap: gap, box: box, in: context, limit: limit) + gapPenalty
        }

        private func secondaryCost(of rect: LayoutRect, at center: LayoutPoint) -> Float {
            let anchor = context.ownPath.nearestAnchor(to: center)
                ?? edgeLabelAnchor(on: context.ownPath.points)
            return anchorDistance(of: rect, anchorX: anchor.x, anchorY: anchor.y, box: box)
        }

        private func consider(
            _ candidate: LayoutPoint, against best: inout Place, allowAboveHardMax: Bool
        ) {
            if isAlmostSamePlace(candidate, center) { return }
            let rect = box.rect(at: candidate)
            let gap = context.ownPath.distance(to: rect)
            if !allowAboveHardMax && gap.isFinite && gap > limits.hardMax { return }
            let primary = primaryCost(of: rect, gap: gap, limit: best.cost.primary)
            if CostLimit(best: best.cost.primary).isExceeded(by: primary) { return }
            let dx = candidate.x - center.x
            let dy = candidate.y - center.y
            let cost = LabelCost(
                primary: primary,
                secondary: secondaryCost(of: rect, at: candidate)
                    + (dx * dx + dy * dy).squareRoot() / box.span * 0.35
            )
            if cost.isBetter(than: best.cost) {
                best = Place(center: candidate, cost: cost, gap: gap)
            }
        }

        private func tightenCandidates() -> [LayoutPoint] {
            let kind = context.kind
            var candidates = CandidateCenters(box: box, bounds: context.bounds)
            candidates.add(center)
            let anchors = searchAnchors(
                on: context.ownPath.points, near: center,
                terminalSegments: kind == .flowchart || kind == .state
            )
            let steps = TighteningSteps.steps(for: kind)
            for anchor in anchors {
                candidates.addBands(around: anchor, tangents: steps.tangents, gaps: steps.gaps)
                candidates.addSweep(
                    around: anchor, tangents: TighteningSteps.localTangents,
                    normals: TighteningSteps.localNormals
                )
            }
            return candidates.centers
        }
    }

    /// The places tried when a label is moved closer to its edge.
    private struct TighteningSteps {
        /// Clear distances to the edge, in user units.
        let gaps: [Float]
        /// Steps along the edge, in label sizes.
        let tangents: [Float]

        static let localTangents: [Float] = [0.0, 0.35, -0.35, 0.8, -0.8]
        static let localNormals: [Float] = [0.0, 0.2, -0.2, 0.45, -0.45]

        static func steps(for kind: DiagramKind) -> TighteningSteps {
            switch kind {
            case .flowchart: return flowchart
            case .state: return state
            default: return other
            }
        }

        private static let flowchart = TighteningSteps(
            gaps: [0.9, 1.4, 1.9, 2.6, 3.6, 4.8, 6.2],
            tangents: [
                0.0, 0.25, -0.25, 0.7, -0.7, 1.3, -1.3, 2.1, -2.1, 3.2, -3.2, 4.4, -4.4,
            ]
        )
        private static let state = TighteningSteps(
            gaps: [0.9, 1.4, 1.9, 2.5, 3.4, 4.4, 5.8],
            tangents: [
                0.0, 0.18, -0.18, 0.5, -0.5, 1.0, -1.0, 1.8, -1.8, 2.8, -2.8, 4.0, -4.0, 5.5,
                -5.5,
            ]
        )
        private static let other = TighteningSteps(
            gaps: [0.8, 1.3, 1.8, 2.4, 3.2, 4.2, 5.6],
            tangents: [0.0, 0.2, -0.2, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, 3.0, -3.0]
        )
    }
}
