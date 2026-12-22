// LayoutInvariants+Flowchart.swift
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

extension LayoutInvariants {
    /// Space that a route must leave around the label of its own edge.
    private static let labelRouteClearance: Float = 0

    /// Check that no part of a flowchart covers another one that it does not belong to.
    static func checkFlowchart(_ layout: Layout, _ report: inout InvariantReport) throws {
        try checkSubgraphOverlaps(layout, &report)

        let visibleNodes = layout.nodes.filter { !$0.value.hidden }.map { id, node in
            (id: id, rect: LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height))
        }
        for (index, edge) in layout.edges.enumerated() {
            try Task.checkCancellation()
            if let label = edge.label, let anchor = edge.labelAnchor {
                let rect = centeredTextRect(anchor, label, pad: labelRouteClearance)
                if pathIntersectsRect(edge.points, rect) {
                    report.add(
                        "route overlaps its own center label box",
                        at: "\(edgePath(edge, index: index)).label"
                    )
                }
            }
            for node in visibleNodes
            where pathIntersectsRect(edge.points, node.rect)
                && node.id != edge.from && node.id != edge.to {
                report.add(
                    "route intersects non-endpoint node '\(node.id)'",
                    at: edgePath(edge, index: index)
                )
            }
        }
    }

    /// Subgraphs with a common node are nested, so only the others are compared.
    private static func checkSubgraphOverlaps(
        _ layout: Layout, _ report: inout InvariantReport
    ) throws {
        for (index, left) in layout.subgraphs.enumerated() {
            try Task.checkCancellation()
            let leftNodes = Set(left.nodes)
            for right in layout.subgraphs[(index + 1)...]
            where rectsOverlap(area(of: left), area(of: right))
                && !right.nodes.contains(where: leftNodes.contains) {
                report.add(
                    "flowchart subgraphs '\(left.label)' and '\(right.label)' overlap",
                    at: "subgraphs"
                )
            }
        }
    }

    private static func area(of subgraph: SubgraphLayout) -> LayoutRect {
        LayoutRect(
            x: subgraph.x, y: subgraph.y, width: subgraph.width, height: subgraph.height
        )
    }

    // MARK: Geometry

    /// The area of a text around its centre, with `pad` on every side.
    static func centeredTextRect(
        _ anchor: LayoutPoint, _ text: TextBlock, pad: Float
    ) -> LayoutRect {
        LayoutRect(
            x: anchor.x - text.width / 2 - pad, y: anchor.y - text.height / 2 - pad,
            width: text.width + pad * 2, height: text.height + pad * 2
        )
    }

    /// Whether two areas have more than their border in common.
    static func rectsOverlap(_ a: LayoutRect, _ b: LayoutRect) -> Bool {
        a.x < b.x + b.width && b.x < a.x + a.width
            && a.y < b.y + b.height && b.y < a.y + a.height
    }

    private static func pathIntersectsRect(_ points: [LayoutPoint], _ rect: LayoutRect) -> Bool {
        zip(points, points.dropFirst()).contains { segmentIntersectsRect(from: $0, to: $1, rect) }
    }

    /// Whether the segment from `a` to `b` touches `rect` or lies inside it.
    ///
    /// The segment is cut off at one side of the rectangle after the other; `entry` and
    /// `exit` are the ends of what remains, from 0 at `a` to 1 at `b`. A rectangle
    /// without an area is never touched.
    private static func segmentIntersectsRect(
        from a: LayoutPoint, to b: LayoutPoint, _ rect: LayoutRect
    ) -> Bool {
        if rect.width <= 0 || rect.height <= 0 { return false }
        let dx = b.x - a.x
        let dy = b.y - a.y
        var entry: Float = 0
        var exit: Float = 1

        /// Cut off at one side. `distance` is how far inside `a` is, and `direction` how
        /// far the segment runs outwards. Returns whether anything remains.
        func clip(direction: Float, distance: Float) -> Bool {
            if abs(direction) <= Float.ulpOfOne { return !(distance < 0) }
            let position = distance / direction
            if direction < 0 {
                if position > exit { return false }
                if position > entry { entry = position }
            } else {
                if position < entry { return false }
                if position < exit { exit = position }
            }
            return true
        }
        return clip(direction: -dx, distance: a.x - rect.x)
            && clip(direction: dx, distance: rect.x + rect.width - a.x)
            && clip(direction: -dy, distance: a.y - rect.y)
            && clip(direction: dy, distance: rect.y + rect.height - a.y)
    }
}
