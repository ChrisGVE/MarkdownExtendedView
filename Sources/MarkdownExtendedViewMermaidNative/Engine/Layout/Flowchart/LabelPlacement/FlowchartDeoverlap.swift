// FlowchartDeoverlap.swift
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
    /// Move centre labels of a flowchart that overlap apart.
    ///
    /// Groups of labels that are close to each other are first assigned places
    /// together. Then labels that still overlap something are moved one by one, and
    /// last the remaining overlapping pairs are separated.
    static func deoverlapFlowchartCenterLabels(
        _ labels: inout CenterLabels, around obstacles: CenterLabelObstacles, fontSize: Float
    ) throws {
        var entries = try flowchartEntries(
            of: labels, bounds: obstacles.bounds, fontSize: fontSize
        )
        if entries.count < 2 { return }

        try applyFlowchartComponentAssignment(&entries, around: obstacles)
        for _ in 0..<10 {
            if try !refineConflictedLabels(&entries, around: obstacles) { break }
        }
        let addsSeparationCandidates = needsSeparationCandidates(entries)
        for _ in 0..<6 {
            try Task.checkCancellation()
            let separated = try separateOnePair(
                of: &entries, around: obstacles,
                addsSeparationCandidates: addsSeparationCandidates
            )
            if !separated { break }
        }
        for entry in entries {
            labels.centers[entry.edgeIndex] = entry.currentCenter
        }
    }

    /// Move every label that overlaps something to its cheapest place, the worst ones
    /// first. Returns whether any label moved.
    private static func refineConflictedLabels(
        _ entries: inout [FlowchartCenterLabelEntry], around obstacles: CenterLabelObstacles
    ) throws -> Bool {
        var rects = RectIndex(entries.map(\.currentObstacleRect))
        var moved = false
        for index in conflictOrder(of: rects, nodes: obstacles.nodes) {
            try Task.checkCancellation()
            let center = refinedCenter(of: entries[index], at: index, among: rects, around: obstacles)
            if !isAlmostSamePlace(center, entries[index].currentCenter) {
                entries[index].currentCenter = center
                rects.replace(at: index, with: entries[index].currentObstacleRect)
                moved = true
            }
        }
        return moved
    }

    /// The labels that overlap another label or a node, the worst ones first.
    private static func conflictOrder(of rects: RectIndex, nodes: RectIndex) -> [Int] {
        var conflicts: [(index: Int, score: Float)] = []
        for (index, rect) in rects.rects.enumerated() {
            var score: Float = 0
            rects.forEach(near: rect) { other in
                let overlap = other == index ? 0 : overlapArea(rect, rects.rects[other])
                if overlap > 0 { score += overlap + 1 }
            }
            nodes.forEach(near: rect) { node in
                let overlap = overlapArea(rect, nodes.rects[node])
                if overlap > 0 { score += overlap * 1.6 + 1 }
            }
            if score > 0 { conflicts.append((index, score)) }
        }
        return sortedStably(conflicts, descending: true, by: \.score).map(\.index)
    }

    /// The limits a place has to respect to be considered.
    struct PlaceLimits {
        /// Whether the label must be neither too close to its edge nor too far away.
        var gap: Bool
        /// Whether the centre of the label must be close to its edge.
        var centerBand: Bool
        /// Whether the label must not overlap another label or a node.
        var noOverlap = false
    }

    /// The cheapest place for the label of `entry`, the one at `index` in `rects`. Limits
    /// are given up one after the other when no candidate respects them.
    private static func refinedCenter(
        of entry: FlowchartCenterLabelEntry, at index: Int, among rects: RectIndex,
        around obstacles: CenterLabelObstacles
    ) -> LayoutPoint {
        func cost(at center: LayoutPoint, limit: CostLimit) -> LabelCost {
            flowchartCenterLabelRefineCost(
                entry, at: center, others: rects, ignoring: index, nodes: obstacles.nodes,
                edges: obstacles.edges, limit: limit
            )
        }
        var best = entry.currentCenter
        var bestCost = cost(at: best, limit: .none)
        let ladder = [
            PlaceLimits(gap: true, centerBand: true),
            PlaceLimits(gap: true, centerBand: false),
            PlaceLimits(gap: false, centerBand: false),
        ]
        for limits in ladder {
            var considered = false
            for candidate in entry.candidates {
                if isAlmostSamePlace(candidate, entry.currentCenter) { continue }
                if limits.centerBand && !isInCenterBand(candidate, entry) { continue }
                if limits.gap && !isAtAllowedGap(candidate, entry) { continue }
                considered = true
                let candidateCost = cost(at: candidate, limit: CostLimit(best: bestCost.primary))
                if candidateCost.isBetter(than: bestCost) {
                    bestCost = candidateCost
                    best = candidate
                }
            }
            if considered { break }
        }
        return best
    }

    static func isInCenterBand(_ center: LayoutPoint, _ entry: FlowchartCenterLabelEntry) -> Bool {
        let distance = entry.path.distance(to: center)
        let band = flowchartPoseCenterBand(entry.path, center, entry.box)
        return !(distance.isFinite && distance > band.hardMax)
    }

    static func isAtAllowedGap(_ center: LayoutPoint, _ entry: FlowchartCenterLabelEntry) -> Bool {
        flowchartOwnGapAllowed(
            entry.path.distance(to: entry.box.rect(at: center)),
            maxGap: OwnEdgeGap.hardMaxFlowchart
        )
    }
}
