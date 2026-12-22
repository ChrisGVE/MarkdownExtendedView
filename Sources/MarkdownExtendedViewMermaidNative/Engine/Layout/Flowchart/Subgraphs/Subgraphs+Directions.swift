// Subgraphs+Directions.swift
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

    /// Rank the members of each subgraph that has a direction of its own.
    ///
    /// The members keep the top left corner of the area they had. A direction equal to
    /// that of the diagram changes nothing.
    ///
    /// - Parameter skipping: subgraphs to leave alone, by index.
    static func applySubgraphDirectionOverrides(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig,
        skipping: Set<Int>
    ) throws {
        for (index, subgraph) in graph.subgraphs.enumerated() where !skipping.contains(index) {
            guard !subgraph.isRegion, let direction = subgraph.direction,
                  direction != graph.direction,
                  let old = MemberBounds(of: subgraph.nodes, in: nodes)
            else { continue }
            try Task.checkCancellation()
            let placed = try placedMembers(
                of: subgraph, graph: graph, direction: direction, config: config, nodes: nodes
            )
            guard let new = MemberBounds(of: subgraph.nodes, in: placed) else { continue }
            for (id, source) in placed {
                guard var node = nodes[id] else { continue }
                node.x = source.x - new.minX + old.minX
                node.y = source.y - new.minY + old.minY
                nodes[id] = node
            }
            mirrorSubgraphNodes(subgraph.nodes, nodes: &nodes, direction: direction)
        }
    }

    /// Copies of the members of `subgraph` alone, ranked in `direction` from the origin.
    static func placedMembers(
        of subgraph: Subgraph, graph: Graph, direction: Direction, config: LayoutConfig,
        nodes: SortedMap<String, NodeLayout>
    ) throws -> SortedMap<String, NodeLayout> {
        var members = SortedMap<String, NodeLayout>()
        // In the order of the map, each one is appended to it.
        for id in subgraph.nodes.sorted(by: String.isOrderedBefore) {
            if let node = nodes[id] { members[id] = node }
        }
        RankPositions.assignPositions(
            nodeIds: subgraph.nodes,
            ranks: try Ranking.computeRanksSubset(
                nodeIds: subgraph.nodes, edges: graph.edges, nodeOrder: graph.nodeOrder
            ),
            direction: direction, config: config, nodes: &members, origin: LayoutPoint(x: 0, y: 0)
        )
        return members
    }

    /// Mirror the members inside their own area for `.rightLeft` and `.bottomTop`.
    static func mirrorSubgraphNodes(
        _ nodeIds: [String], nodes: inout SortedMap<String, NodeLayout>, direction: Direction
    ) {
        guard direction == .rightLeft || direction == .bottomTop,
              let bounds = MemberBounds(of: nodeIds, in: nodes)
        else { return }
        for id in nodeIds {
            guard var node = nodes[id] else { continue }
            if direction == .rightLeft {
                node.x = bounds.minX + (bounds.maxX - (node.x + node.width))
            } else {
                node.y = bounds.minY + (bounds.maxY - (node.y + node.height))
            }
            nodes[id] = node
        }
    }
}
