// VisualObjectives+Overlaps.swift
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

extension VisualObjectives {

    /// Move overlapping nodes apart, across the direction of the ranks.
    ///
    /// Of two nodes, the one that comes later in the source moves, with its whole
    /// subgraph when the nodes are in two different subgraphs of a flowchart. A node can
    /// be moved onto a third one, so several passes are made.
    static func resolveNodeOverlaps(
        graph: Graph, nodes: inout NodeBoxes, config: LayoutConfig
    ) throws {
        let horizontal = graph.direction.isHorizontal
        let gap = Float.maximum(
            config.nodeSpacing * LayoutConstants.overlapMinGapRatio,
            LayoutConstants.overlapMinGapFloor
        )
        let groups = try FlowchartGroups(graph: graph, nodes: nodes)
        let visible = visibleNodesInSourceOrder(graph: graph, nodes: nodes)
        guard visible.count >= 2 else { return }

        for _ in 0..<LayoutConstants.overlapResolvePasses {
            var moved = false
            for (position, a) in visible.enumerated() {
                try Task.checkCancellation()
                for b in visible[(position + 1)...] {
                    guard let distance = distanceApart(
                        nodes.boxes[a.number].rect, nodes.boxes[b.number].rect, gap: gap,
                        horizontal: horizontal, isInOrder: b.order >= a.order
                    ) else { continue }
                    for number in groups?.nodesToMove(with: b.number, awayFrom: a.number)
                        ?? [b.number] {
                        nodes.boxes[number].shiftCross(by: distance, horizontal: horizontal)
                    }
                    moved = true
                }
            }
            if !moved { break }
        }
    }

    /// The numbers of the nodes that are drawn, with their positions in the source. Nodes
    /// without a position come last.
    private static func visibleNodesInSourceOrder(
        graph: Graph, nodes: NodeBoxes
    ) -> [(number: Int, order: Int)] {
        var visible: [(number: Int, order: Int)] = []
        for (number, box) in nodes.boxes.enumerated() where !box.isHidden {
            visible.append((number, graph.nodeOrder[box.id] ?? .max))
        }
        return visible.sorted { a, b in
            a.order == b.order ? a.number < b.number : a.order < b.order
        }
    }

    /// How far `b` has to move to leave `gap` between it and `a`, or `nil` when the two
    /// do not overlap.
    ///
    /// `b` moves to the side on which its centre is. When the centres are at the same
    /// place, it moves forwards if `isInOrder`, and backwards otherwise.
    @inline(__always)
    private static func distanceApart(
        _ a: LayoutRect, _ b: LayoutRect, gap: Float, horizontal: Bool, isInOrder: Bool
    ) -> Float? {
        let overlap = overlap(a, b)
        if overlap.x <= 0 || overlap.y <= 0 { return nil }
        let centerA = horizontal ? a.y + a.height / 2 : a.x + a.width / 2
        let centerB = horizontal ? b.y + b.height / 2 : b.x + b.width / 2
        var isForward = centerB >= centerA
        if abs(centerB - centerA) < LayoutConstants.overlapCenterThreshold {
            isForward = isInOrder
        }
        let distance = (horizontal ? overlap.y : overlap.x) + gap
        return isForward ? distance : -distance
    }

    /// Width and height of the area that two rectangles share. One of them is 0 or less
    /// when there is no such area.
    @inline(__always)
    private static func overlap(_ a: LayoutRect, _ b: LayoutRect) -> (x: Float, y: Float) {
        (
            Float.minimum(a.x + a.width, b.x + b.width) - Float.maximum(a.x, b.x),
            Float.minimum(a.y + a.height, b.y + b.height) - Float.maximum(a.y, b.y)
        )
    }

    /// Whether two of the nodes that are drawn overlap.
    static func hasVisibleNodeOverlap(_ nodes: NodeBoxes) throws -> Bool {
        let rects = LabelPlacement.sortedStably(
            nodes.boxes.filter { !$0.isHidden }.map(\.rect), by: \.x
        )
        for (position, a) in rects.enumerated() {
            try Task.checkCancellation()
            for b in rects[(position + 1)...] {
                if b.x >= a.x + a.width { break }
                let overlap = overlap(a, b)
                if overlap.x > 0, overlap.y > 0 { return true }
            }
        }
        return false
    }
}
