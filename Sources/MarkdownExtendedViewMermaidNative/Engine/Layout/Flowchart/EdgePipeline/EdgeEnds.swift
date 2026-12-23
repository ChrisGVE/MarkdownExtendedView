// EdgeEnds.swift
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

/// The two boxes that an edge connects.
struct EdgeEnds: Equatable, Sendable {
    var from: NodeLayout
    var to: NodeLayout

    /// Width and height of the box that stands for a subgraph.
    private static let anchorSize: Float = 2

    /// Vector from the centre of the source to that of the target.
    var centerDistance: (dx: Float, dy: Float) {
        let from = Self.center(of: self.from)
        let to = Self.center(of: self.to)
        return (to.x - from.x, to.y - from.y)
    }

    static func center(of node: NodeLayout) -> LayoutPoint {
        LayoutPoint(x: node.x + node.width / 2, y: node.y + node.height / 2)
    }

    /// The ends of each edge, by index into `Graph.edges`; `nil` where a node is
    /// missing.
    static func resolve(_ input: EdgePipeline.Input) throws -> [EdgeEnds?] {
        try resolve(graph: input.graph, nodes: input.nodes, subgraphs: input.subgraphs)
    }

    /// The ends of each edge, by index into `Graph.edges`; `nil` where a node is
    /// missing.
    static func resolve(
        graph: Graph, nodes: SortedMap<String, NodeLayout>, subgraphs: [SubgraphLayout]
    ) throws -> [EdgeEnds?] {
        func end(_ node: NodeLayout, isFrom: Bool) -> NodeLayout {
            guard let index = node.anchorSubgraph, subgraphs.indices.contains(index) else { return node }
            return anchorLayoutForEdge(
                node, subgraph: subgraphs[index], direction: graph.direction, isFrom: isFrom
            )
        }
        return try graph.edges.map { edge in
            try Task.checkCancellation()
            guard let from = nodes[edge.from], let to = nodes[edge.to] else { return nil }
            return EdgeEnds(from: end(from, isFrom: true), to: end(to, isFrom: false))
        }
    }

    /// The box at which an edge touches `subgraph`: a small one in the middle of the
    /// last side in the direction of the diagram, or of the first side for a target.
    ///
    /// - Parameter anchor: The node that stands for the subgraph.
    static func anchorLayoutForEdge(
        _ anchor: NodeLayout, subgraph: SubgraphLayout, direction: Direction, isFrom: Bool
    ) -> NodeLayout {
        var node = anchor
        node.width = anchorSize
        node.height = anchorSize
        if direction.isHorizontal {
            node.x = isFrom ? subgraph.x + subgraph.width - anchorSize : subgraph.x
            node.y = subgraph.y + subgraph.height / 2 - anchorSize / 2
        } else {
            node.x = subgraph.x + subgraph.width / 2 - anchorSize / 2
            node.y = isFrom ? subgraph.y + subgraph.height - anchorSize : subgraph.y
        }
        return node
    }
}
