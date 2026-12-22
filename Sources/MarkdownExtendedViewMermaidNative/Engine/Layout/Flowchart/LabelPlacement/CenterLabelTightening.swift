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
        let fixedGrid = ObstacleGrid(obstacles.nodes)
        for _ in 0..<(isStateOrClass ? 6 : 4) {
            var moved = false
            for index in labelsByGap(labels, locked: locked, above: limits.target + 0.3) {
                try Task.checkCancellation()
                guard let (box, center) = labels.placed(index) else { continue }
                var occupied = fixedGrid
                for other in labels.boxes.indices where other != index {
                    guard let (box, center) = labels.placed(other) else { continue }
                    occupied.append(box.obstacleRect(at: center, kind: obstacles.kind))
                }
                let search = TighteningSearch(
                    box: box, center: center, limits: limits,
                    context: labels.penaltyContext(
                        for: index, occupied: occupied, around: obstacles
                    )
                )
                if let better = search.betterCenter() {
                    labels.centers[index] = better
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
            let gap = polylineRectDistance(labels.paths[index], box.rect(at: center))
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
            let gap = polylineRectDistance(context.ownPath, rect)
            return Place(center: center, cost: cost(at: center, rect, gap: gap), gap: gap)
        }

        private func cost(at center: LayoutPoint, _ rect: LayoutRect, gap: Float) -> LabelCost {
            let anchor = edgeLabelAnchor(on: context.ownPath, nearestTo: center)
                ?? edgeLabelAnchor(on: context.ownPath)
            var cost = labelPenalties(
                rect, anchorX: anchor.x, anchorY: anchor.y, box: box, in: context
            )
            cost.primary += centerLabelGapPenalty(gap, limits: limits)
            return cost
        }

        private func consider(
            _ candidate: LayoutPoint, against best: inout Place, allowAboveHardMax: Bool
        ) {
            if isAlmostSamePlace(candidate, center) { return }
            let rect = box.rect(at: candidate)
            let gap = polylineRectDistance(context.ownPath, rect)
            if !allowAboveHardMax && gap.isFinite && gap > limits.hardMax { return }
            var cost = cost(at: candidate, rect, gap: gap)
            let dx = candidate.x - center.x
            let dy = candidate.y - center.y
            cost.secondary += (dx * dx + dy * dy).squareRoot() / box.span * 0.35
            if cost.isBetter(than: best.cost) {
                best = Place(center: candidate, cost: cost, gap: gap)
            }
        }

        private func tightenCandidates() -> [LayoutPoint] {
            let kind = context.kind
            var candidates = CandidateCenters(box: box, bounds: context.bounds)
            candidates.add(center)
            let anchors = searchAnchors(
                on: context.ownPath, near: center,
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
