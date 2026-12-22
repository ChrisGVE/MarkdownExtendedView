// NodeLayouts.swift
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

/// Turns the nodes of a graph into measured nodes that are not placed yet.
enum NodeLayouts {

    /// A node of the given size at the origin.
    static func buildNodeLayout(
        _ node: Node, label: TextBlock, width: Float, height: Float, style: NodeStyle, graph: Graph
    ) -> NodeLayout {
        NodeLayout(
            id: node.id, x: 0, y: 0, width: width, height: height, label: label,
            shape: node.shape, style: style, link: graph.nodeLinks[node.id], anchorSubgraph: nil,
            hidden: false, icon: nil
        )
    }

    /// Every node of `graph`, measured and styled, by id.
    static func buildGraphNodeLayouts(
        _ graph: Graph, theme: Theme, config: LayoutConfig
    ) throws -> SortedMap<String, NodeLayout> {
        var nodes = SortedMap<String, NodeLayout>()
        for (_, node) in graph.nodes {
            try Task.checkCancellation()
            let label = LayoutText.measureLabel(node.label, theme: theme, config: config)
            let size = NodeSizing.shapeSize(
                node.shape, label: label, config: config, theme: theme, kind: graph.kind
            )
            nodes[node.id] = buildNodeLayout(
                node, label: label, width: size.width, height: size.height,
                style: NodeStyles.resolveNodeStyle(node.id, graph: graph), graph: graph
            )
        }
        return nodes
    }
}
