// FlowchartRefineCost.swift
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
    /// The cost of placing the label of `entry` at `center`. `others` are the areas of
    /// the labels, of which the one at `ignoredIndex` does not count; the secondary cost
    /// is the distance from the initial place.
    ///
    /// When the primary cost exceeds `limit`, the result can be too low, but it exceeds
    /// `limit` as well.
    static func flowchartCenterLabelRefineCost(
        _ entry: FlowchartCenterLabelEntry, at center: LayoutPoint, others: RectIndex,
        ignoring ignoredIndex: Int? = nil, nodes: RectIndex, edges: EdgeObstacles,
        limit: CostLimit = .none
    ) -> LabelCost {
        let box = entry.box
        let obstacleRect = box.obstacleRect(at: center, kind: .flowchart)
        let pose = entry.path.pose(of: center)
        let ownEdge = ownEdgePenalty(entry, at: center, pose: pose)
        let edgeCenter = edgeCenterPenalty(entry, at: center, pose: pose)
        let dx = center.x - entry.initialCenter.x
        let dy = center.y - entry.initialCenter.y
        let secondary = (dx * dx + dy * dy).squareRoot() / box.span

        /// The primary cost, from the cost of what the label touches.
        func cost(_ contacts: Float, _ foreignEdges: Float = 0) -> LabelCost {
            LabelCost(primary: contacts + ownEdge + foreignEdges + edgeCenter, secondary: secondary)
        }
        var primary: Float = 0
        if limit.isExceeded(by: cost(primary).primary) { return cost(primary) }
        let nodeContact = contact(of: obstacleRect, with: nodes, ignoring: nil)
        primary = Float(nodeContact.count) * 130
        primary += (nodeContact.area / box.area) * 48
        primary += nodeContact.missingGap * 6
        if limit.isExceeded(by: cost(primary).primary) { return cost(primary) }
        let labelContact = contact(of: obstacleRect, with: others, ignoring: ignoredIndex)
        primary += Float(labelContact.count) * 115
        primary += (labelContact.area / box.area) * 42
        primary += labelContact.missingGap * 5
        if limit.isExceeded(by: cost(primary).primary) { return cost(primary) }
        return cost(primary, foreignEdgePenalty(entry, obstacleRect, edges: edges))
    }

    /// How a label touches other rectangles.
    private struct Contact {
        /// Number of rectangles it overlaps.
        var count = 0
        var area: Float = 0
        /// Sum of what is missing from the wanted gap to those it does not overlap.
        var missingGap: Float = 0

        @inline(__always)
        mutating func add(_ rect: LayoutRect, _ obstacle: LayoutRect) {
            let overlap = overlapArea(rect, obstacle)
            if overlap > 0 {
                area += overlap
                count += 1
                return
            }
            let gap = rectGap(rect, obstacle)
            if gap < flowchartLabelSoftGap { missingGap += flowchartLabelSoftGap - gap }
        }
    }

    /// Rectangles farther away than the wanted gap add nothing and are left out.
    private static func contact(
        of rect: LayoutRect, with obstacles: RectIndex, ignoring ignoredIndex: Int?
    ) -> Contact {
        var contact = Contact()
        obstacles.forEach(near: rect, within: flowchartLabelSoftGap) { index in
            if index != ignoredIndex { contact.add(rect, obstacles.rects[index]) }
        }
        return contact
    }

    /// Cost of a shift along the edge and of a wrong distance to it.
    private static func ownEdgePenalty(
        _ entry: FlowchartCenterLabelEntry, at center: LayoutPoint, pose: PathPose?
    ) -> Float {
        let box = entry.box
        var penalty: Float = 0
        if let pose {
            let alongDrift = abs(pose.along - entry.initialPose.along)
            penalty += alongDrift * alongDrift * 2.2
            let normalScale = Float.maximum(box.height + 2 * box.padding.y, 1)
            let normalDrift =
                abs(pose.signedDistance - entry.initialPose.signedDistance) / normalScale
            penalty += normalDrift * normalDrift * 1.6
        }
        let gap = entry.path.distance(to: box.rect(at: center))
        guard gap.isFinite else { return penalty }

        let target = OwnEdgeGap.targetFlowchart
        if gap < target {
            let shortage = (target - gap) / target
            penalty += shortage * shortage * 7.8
            if gap < 1 {
                let under = 1 - gap
                penalty += under * under * 8
            }
        } else {
            let excess = (gap - target) / target
            penalty += excess * excess * 1.35
            if excess > 2 { penalty += (excess - 2) * 2.8 }
        }
        if gap > OwnEdgeGap.softMaxFlowchart {
            let over = gap - OwnEdgeGap.softMaxFlowchart
            penalty += over * over * Weight.softMaxGapFlowchart
        }
        if gap > OwnEdgeGap.hardMaxFlowchart {
            penalty += (gap - OwnEdgeGap.hardMaxFlowchart) * Weight.hardMaxGapFlowchart
        }
        if gap <= OwnEdgeGap.touch { penalty += 80 }
        return penalty
    }

    /// Cost of covering or almost touching other edges.
    private static func foreignEdgePenalty(
        _ entry: FlowchartCenterLabelEntry, _ rect: LayoutRect, edges: EdgeObstacles
    ) -> Float {
        var contact = Contact()
        edges.grid.forEachIndex(near: rect, within: flowchartLabelSoftGap) { index in
            edges.owners[index] != entry.edgeIndex
                && rectGap(rect, edges.grid.rects[index]) < flowchartLabelSoftGap ? .take : .skip
        } _: { index in
            contact.add(rect, edges.grid.rects[index])
        }
        return (contact.area / entry.box.area) * 48
            + (contact.count > 0 ? 130 : 0)
            + contact.missingGap * 6.5
    }

    /// Cost of a wrong distance between the centre of the label and the edge, and of a
    /// large shift along the edge.
    private static func edgeCenterPenalty(
        _ entry: FlowchartCenterLabelEntry, at center: LayoutPoint, pose: PathPose?
    ) -> Float {
        let distance = entry.path.distance(to: center)
        let band = flowchartPoseCenterBand(entry.path, center, entry.box)
        var penalty: Float = 0
        if distance < band.target {
            let shortage = (band.target - distance) / Float.maximum(band.target, 1e-3)
            penalty += shortage * shortage * 2.4
        }
        if distance > band.target {
            let excess = (distance - band.target) / Float.maximum(band.target, 1e-3)
            penalty += excess * excess * 1.3
        }
        if distance > band.softMax {
            let over = distance - band.softMax
            penalty += over * over * 2.8
        }
        if distance > band.hardMax {
            penalty += (distance - band.hardMax) * 20
        }
        guard let pose else { return penalty }

        let box = entry.box
        let pathLength = Float.maximum(entry.path.length, 1)
        let shift = abs(pose.along - entry.initialPose.along) * pathLength
        let wantedShift = clamp(box.width * 0.95 + box.height * 0.35 + 8, 10, 28)
        let softShift = Float.minimum(wantedShift, pathLength * 0.28 + 2)
        let hardShift = Float.maximum(softShift * 2.2, softShift + 10)
        if shift > softShift {
            let ratio = (shift - softShift) / Float.maximum(softShift, 1)
            penalty += ratio * ratio * 12
        }
        if shift > hardShift {
            penalty += (shift - hardShift) * 0.45
        }
        penalty += abs(pose.signedDistance - entry.initialPose.signedDistance) * 0.03
        return penalty
    }
}
