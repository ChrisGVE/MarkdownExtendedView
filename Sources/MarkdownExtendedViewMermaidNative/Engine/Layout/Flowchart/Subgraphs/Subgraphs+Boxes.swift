// Subgraphs+Boxes.swift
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
extension Subgraphs {

    /// The boxes of the subgraphs that have a placed member, largest first.
    ///
    /// Each box also surrounds the boxes inside it, except those of regions.
    static func buildSubgraphLayouts(
        _ graph: Graph, nodes: SortedMap<String, NodeLayout>, theme: Theme, config: LayoutConfig
    ) throws -> [SubgraphLayout] {
        var boxes: [SubgraphLayout?] = []
        for subgraph in graph.subgraphs {
            try Task.checkCancellation()
            boxes.append(memberBox(
                of: subgraph, graph: graph, nodes: nodes, theme: theme, config: config
            ))
        }
        if boxes.lazy.compactMap({ $0 }).count > 1 {
            try growAroundInnerBoxes(&boxes, graph: graph, theme: theme)
        }
        return boxes.compactMap { $0 }.enumerated()
            .sorted { left, right in
                let leftArea = left.element.width * left.element.height
                let rightArea = right.element.width * right.element.height
                if leftArea > rightArea { return true }
                if leftArea < rightArea { return false }
                return left.offset < right.offset
            }
            .map(\.element)
    }

    /// The box around the members of `subgraph`, at least as wide as its title.
    private static func memberBox(
        of subgraph: Subgraph, graph: Graph, nodes: SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) -> SubgraphLayout? {
        guard let bounds = MemberBounds(of: subgraph.nodes, in: nodes) else { return nil }
        var labelBlock = LayoutText.measureLabel(subgraph.label, theme: theme, config: config)
        if subgraph.hasBlankLabel {
            labelBlock.width = 0
            labelBlock.height = 0
        }
        let padding = subgraphPaddingFromLabel(
            subgraph, graph: graph, theme: theme, labelBlock: labelBlock
        )
        let memberWidth = bounds.width + padding.x * 2
        let width = subgraph.hasBlankLabel
            ? memberWidth : Float.maximum(memberWidth, labelBlock.width + padding.x * 2)
        let extraWidth = width - memberWidth
        return SubgraphLayout(
            label: subgraph.label, labelBlock: labelBlock, nodes: subgraph.nodes,
            x: bounds.minX - padding.x - extraWidth / 2, y: bounds.minY - padding.top,
            width: width, height: bounds.height + padding.bottom + padding.top,
            style: resolveSubgraphStyle(subgraph, graph: graph), icon: subgraph.icon
        )
    }

    /// Make each box surround those of all subgraphs inside it, with a margin.
    private static func growAroundInnerBoxes(
        _ boxes: inout [SubgraphLayout?], graph: Graph, theme: Theme
    ) throws {
        let margin = graph.kind == .state ? Float.maximum(theme.fontSize * 1.8, 24) : 12
        let tree = try SubgraphTree(graph)
        let order = tree.outerFirst()
        // The subgraphs inside the one at a position of `order` directly follow it.
        var innerCounts = [Int](repeating: 0, count: boxes.count)
        for (position, index) in order.enumerated().reversed() {
            try Task.checkCancellation()
            if let parent = tree.parents[index] { innerCounts[parent] += innerCounts[index] + 1 }
            guard var box = boxes[index] else { continue }
            for inner in order[(position + 1)...].prefix(innerCounts[index])
            where !graph.subgraphs[inner].isRegion {
                if let innerBox = boxes[inner] { box.surround(innerBox, margin: margin) }
            }
            boxes[index] = box
        }
    }

    // MARK: Nodes outside

    /// Move each node of a state diagram that is in no subgraph, but would be drawn over
    /// one, to below it.
    ///
    /// The nodes that share the id or label of a subgraph stay.
    static func pushNonMembersOutOfSubgraphs(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws {
        if graph.subgraphs.isEmpty { return }
        var staying: Set<String> = []
        var areas: [MemberBounds] = []
        for subgraph in graph.subgraphs {
            try Task.checkCancellation()
            staying.formUnion(subgraph.nodes)
            if let id = subgraph.id { staying.insert(id) }
            if !subgraph.label.isEmpty { staying.insert(subgraph.label) }
            let padding = subgraphPadding(subgraph, graph: graph, theme: theme, config: config)
            // Without members, the area is the single point at the origin.
            areas.append(
                MemberBounds(of: subgraph.nodes, in: nodes)?.padded(by: padding) ?? .origin
            )
        }

        let gap = config.nodeSpacing * 0.5
        for id in nodes.keys where !staying.contains(id) {
            try Task.checkCancellation()
            guard let node = nodes[id] else { continue }
            let covered = areas.first { area in
                node.x + node.width > area.minX && node.x < area.maxX
                    && node.y + node.height > area.minY && node.y < area.maxY
            }
            if let covered { nodes[id]?.y = covered.maxY + gap }
        }
    }
}

private extension MemberBounds {
    static let origin: MemberBounds = {
        var bounds = MemberBounds()
        bounds.minX = 0
        bounds.minY = 0
        bounds.maxX = 0
        bounds.maxY = 0
        return bounds
    }()
}

private extension SubgraphLayout {
    /// Grow until `inner` and a margin around it fit inside.
    mutating func surround(_ inner: SubgraphLayout, margin: Float) {
        let left = Float.minimum(x, inner.x - margin)
        let top = Float.minimum(y, inner.y - margin)
        let right = Float.maximum(x + width, inner.x + inner.width + margin)
        let bottom = Float.maximum(y + height, inner.y + inner.height + margin)
        x = left
        y = top
        width = right - left
        height = bottom - top
    }
}
