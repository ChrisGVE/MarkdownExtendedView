// FlowchartPairSeparation.swift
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
    /// Whether places right beside the other label of a pair are tried as well. They
    /// help when most edges are more horizontal than vertical and the labels still
    /// overlap noticeably.
    static func needsSeparationCandidates(_ entries: [FlowchartCenterLabelEntry]) -> Bool {
        let overlap = CenterLabelOverlapScore(
            rects: entries.map { $0.box.rect(at: $0.currentCenter) }
        )
        let wideCount = entries.filter { isWiderThanTall($0.path) }.count
        return wideCount * 2 >= entries.count && overlap.count > 0 && overlap.total >= 10
    }

    /// Move one label of the first overlapping pair for which that is possible.
    /// Returns whether a label moved.
    static func separateOnePair(
        of entries: inout [FlowchartCenterLabelEntry], around obstacles: CenterLabelObstacles,
        addsSeparationCandidates: Bool
    ) -> Bool {
        let rects = entries.map(\.currentObstacleRect)
        for first in rects.indices {
            for second in rects.indices.dropFirst(first + 1)
            where overlapArea(rects[first], rects[second]) > labelOverlapWideThreshold {
                for (index, blocking) in [(first, second), (second, first)] {
                    let search = SeparationSearch(
                        entry: entries[index], rects: rects, index: index, blocking: blocking,
                        obstacles: obstacles, addsSeparationCandidates: addsSeparationCandidates
                    )
                    if let center = search.bestCenter(),
                        !isAlmostSamePlace(center, entries[index].currentCenter) {
                        entries[index].currentCenter = center
                        return true
                    }
                }
            }
        }
        return false
    }

    /// The search for a place where one label of an overlapping pair is clear.
    private struct SeparationSearch {
        let entry: FlowchartCenterLabelEntry
        let others: [LayoutRect]
        let candidates: [LayoutPoint]
        let obstacles: CenterLabelObstacles
        let ladder: [PlaceLimits]

        init(
            entry: FlowchartCenterLabelEntry, rects: [LayoutRect], index: Int, blocking: Int,
            obstacles: CenterLabelObstacles, addsSeparationCandidates: Bool
        ) {
            self.entry = entry
            self.obstacles = obstacles
            var others = rects
            others.remove(at: index)
            self.others = others

            var ladder = [PlaceLimits(gap: true, centerBand: true, noOverlap: true)]
            if addsSeparationCandidates {
                candidates = Self.candidates(
                    for: entry, beside: rects[blocking], bounds: obstacles.bounds
                )
                ladder += [
                    PlaceLimits(gap: true, centerBand: false, noOverlap: true),
                    PlaceLimits(gap: false, centerBand: false, noOverlap: true),
                ]
            } else {
                candidates = entry.candidates
            }
            ladder += [
                PlaceLimits(gap: true, centerBand: true),
                PlaceLimits(gap: true, centerBand: false),
                PlaceLimits(gap: false, centerBand: false),
            ]
            self.ladder = ladder
        }

        /// The cheapest place under the first limits that any candidate respects.
        func bestCenter() -> LayoutPoint? {
            for limits in ladder {
                if let center = bestCenter(within: limits) { return center }
            }
            return nil
        }

        private func bestCenter(within limits: PlaceLimits) -> LayoutPoint? {
            var best: LayoutPoint?
            var bestCost = LabelCost.unplaced
            for candidate in candidates {
                if limits.centerBand && !isInCenterBand(candidate, entry) { continue }
                let overlapPenalty = overlapPenalty(at: candidate)
                if limits.noOverlap && overlapPenalty != nil { continue }
                if limits.gap && !isAtAllowedGap(candidate, entry) { continue }
                var cost = flowchartCenterLabelRefineCost(
                    entry, at: candidate, others: others, nodes: obstacles.nodes,
                    edges: obstacles.edges
                )
                cost.primary += overlapPenalty ?? 0
                if best == nil || cost.isBetter(than: bestCost) {
                    best = candidate
                    bestCost = cost
                }
            }
            return best
        }

        /// Additional cost of overlapping labels and nodes, or `nil` without overlap.
        private func overlapPenalty(at center: LayoutPoint) -> Float? {
            let rect = entry.box.obstacleRect(at: center, kind: .flowchart)
            var penalty: Float = 0
            var overlaps = false
            for other in others {
                let overlap = overlapArea(rect, other)
                if overlap > labelOverlapWideThreshold {
                    overlaps = true
                    penalty += (overlap / entry.box.area) * 140
                }
            }
            for node in obstacles.nodes {
                let overlap = overlapArea(rect, node)
                if overlap > labelOverlapWideThreshold {
                    overlaps = true
                    penalty += (overlap / entry.box.area) * 180
                }
            }
            return overlaps ? penalty : nil
        }

        /// The candidates of `entry`, and the places left, right, above and below of the
        /// other label of the pair.
        private static func candidates(
            for entry: FlowchartCenterLabelEntry, beside blocking: LayoutRect, bounds: Bounds?
        ) -> [LayoutPoint] {
            let box = entry.box
            let halfWidth = box.width * 0.5 + box.padding.x + flowchartLabelClearancePad
            let halfHeight = box.height * 0.5 + box.padding.y + flowchartLabelClearancePad
            let gap: Float = 2
            let left = blocking.x - gap - halfWidth
            let right = blocking.x + blocking.width + gap + halfWidth
            let above = blocking.y - gap - halfHeight
            let below = blocking.y + blocking.height + gap + halfHeight
            var beside = CandidateCenters(box: box, bounds: bounds)
            for center in [entry.currentCenter, entry.initialCenter] {
                beside.add(LayoutPoint(x: left, y: center.y))
                beside.add(LayoutPoint(x: right, y: center.y))
            }
            for center in [entry.currentCenter, entry.initialCenter] {
                beside.add(LayoutPoint(x: center.x, y: above))
                beside.add(LayoutPoint(x: center.x, y: below))
            }
            var all = CandidateCenters(box: box, bounds: nil, centers: entry.candidates)
            for center in beside.centers { all.add(center) }
            return all.centers
        }
    }
}
