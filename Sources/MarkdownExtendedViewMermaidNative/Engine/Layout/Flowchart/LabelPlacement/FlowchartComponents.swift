// FlowchartComponents.swift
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
    /// One place for a flowchart label, with what it is judged by.
    struct FlowchartCenterCandidate {
        let center: LayoutPoint
        let rect: LayoutRect
        var cost: LabelCost
        /// Distance between the label and its edge.
        let ownGap: Float
        /// Distance between the centre of the label and its edge.
        let centerDistance: Float
        let band: CenterBand
        /// Overlap with nodes and subgraph titles.
        let nodeOverlapCount: Int
        let nodeOverlapArea: Float
        let pose: PathPose

        var isWithinHardMax: Bool { centerDistance <= band.hardMax }
    }

    /// Find places for labels that are close to each other together, group by group.
    /// Groups of more than 12 labels are left to the passes that follow.
    static func applyFlowchartComponentAssignment(
        _ entries: inout [FlowchartCenterLabelEntry], around obstacles: CenterLabelObstacles
    ) throws {
        let components = flowchartEntryComponents(entries)
            .filter { $0.count <= LabelBeamSearch.maxComponentSize }
        var table = [[FlowchartCenterCandidate]](repeating: [], count: entries.count)
        for index in components.joined() {
            try Task.checkCancellation()
            table[index] = buildFlowchartCandidateSet(for: entries[index], around: obstacles)
        }
        var search = LabelBeamSearch()
        for component in components {
            let assignment = try search.solve(
                component, candidates: table, entries: entries, enforceCenterBand: true
            ) ?? search.solve(
                component, candidates: table, entries: entries, enforceCenterBand: false
            )
            for (index, candidate) in assignment ?? [] {
                entries[index].currentCenter = table[index][candidate].center
            }
        }
    }

    /// The candidates of `entry`, cheapest first. At most 220 are kept.
    private static func buildFlowchartCandidateSet(
        for entry: FlowchartCenterLabelEntry, around obstacles: CenterLabelObstacles
    ) -> [FlowchartCenterCandidate] {
        let centers = CandidateCenters.extend(
            entry.candidates, by: [entry.currentCenter, entry.initialCenter]
        )
        let scored = centers.compactMap { center in
            flowchartCandidate(for: entry, at: center, around: obstacles)
        }
        // No two centres are the same, so the order is fully determined.
        let sorted = scored.sorted { a, b in
            if a.cost.primary != b.cost.primary { return a.cost.primary < b.cost.primary }
            let aGap = abs(a.ownGap - OwnEdgeGap.targetFlowchart)
            let bGap = abs(b.ownGap - OwnEdgeGap.targetFlowchart)
            if aGap != bGap { return aGap < bGap }
            if a.cost.secondary != b.cost.secondary { return a.cost.secondary < b.cost.secondary }
            if a.center.x != b.center.x { return a.center.x < b.center.x }
            return a.center.y < b.center.y
        }
        return Array(sorted.prefix(220))
    }

    /// The candidate at `center`, or `nil` when that is far away from the edge.
    private static func flowchartCandidate(
        for entry: FlowchartCenterLabelEntry, at center: LayoutPoint,
        around obstacles: CenterLabelObstacles
    ) -> FlowchartCenterCandidate? {
        let ownGap = entry.path.distance(to: entry.box.rect(at: center))
        if ownGap.isFinite && ownGap > OwnEdgeGap.hardMaxFlowchart + 4 { return nil }
        let distance = entry.path.distance(to: center)
        let band = flowchartPoseCenterBand(entry.path, center, entry.box)
        let rect = entry.box.obstacleRect(at: center, kind: .flowchart)
        let nodeOverlap = overlapStats(rect, obstacles.nodes, threshold: labelOverlapWideThreshold)
        let pose = entry.path.pose(of: center) ?? PathPose(along: 0.5, signedDistance: 0)

        var cost = flowchartCenterLabelRefineCost(
            entry, at: center, others: [], nodes: obstacles.nodes, edges: obstacles.edges
        )
        if ownGap.isFinite && ownGap > 4 {
            let over = ownGap - 4
            cost.primary += over * over * 2
        }
        if distance > band.softMax {
            let over = distance - band.softMax
            cost.primary += over * over * 2.2
        }
        if distance > band.hardMax {
            cost.primary += (distance - band.hardMax) * 18
        }
        cost.primary += Float(nodeOverlap.count) * 1.5 + nodeOverlap.area * 0.002
        let alongShift = abs(pose.along - entry.initialPose.along)
        let distanceShift = abs(pose.signedDistance - entry.initialPose.signedDistance)
        cost.primary += alongShift * 0.045 + distanceShift * 0.012
        return FlowchartCenterCandidate(
            center: center, rect: rect, cost: cost, ownGap: ownGap, centerDistance: distance,
            band: band, nodeOverlapCount: nodeOverlap.count, nodeOverlapArea: nodeOverlap.area,
            pose: pose
        )
    }

    /// The groups of labels connected by overlaps or by gaps of at most 24. Each group
    /// is in ascending order.
    private static func flowchartEntryComponents(
        _ entries: [FlowchartCenterLabelEntry]
    ) -> [[Int]] {
        let index = RectIndex(entries.map(\.currentObstacleRect))
        let rects = index.rects
        var neighbors = [[Int]](repeating: [], count: rects.count)
        for first in rects.indices {
            index.forEach(near: rects[first], within: 24) { second in
                guard second > first else { return }
                let overlaps =
                    overlapArea(rects[first], rects[second]) > labelOverlapWideThreshold
                if overlaps || rectGap(rects[first], rects[second]) <= 24 {
                    neighbors[first].append(second)
                    neighbors[second].append(first)
                }
            }
        }

        var components: [[Int]] = []
        var seen = [Bool](repeating: false, count: rects.count)
        for start in rects.indices where !seen[start] {
            seen[start] = true
            var stack = [start]
            var component = [start]
            while let index = stack.popLast() {
                for next in neighbors[index] where !seen[next] {
                    seen[next] = true
                    stack.append(next)
                    component.append(next)
                }
            }
            components.append(component.sorted())
        }
        return components
    }
}
