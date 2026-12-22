// ManualLayout.swift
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

/// Places the nodes of a flowchart, or of a kind laid out like one, by ranks.
///
/// Along the direction of the graph, each rank follows the one before. Across it,
/// the nodes of a rank line up with their neighbours as far as spacing allows.
enum ManualLayout {

    /// Set the position of every node of `nodeIds`.
    ///
    /// `nodes` holds the measured nodes; the ones not listed in `nodeIds` stay where
    /// they are. `edges` may lead to other nodes: such edges are ignored.
    static func assignPositionsManual(
        graph: Graph, nodeIds: [String], edges: [Edge], config: LayoutConfig,
        nodes: inout SortedMap<String, NodeLayout>
    ) throws {
        let numbering = NodeNumbering(nodeIds)
        let ownEdges = edges.filter { numbering.numberedEdge(for: $0) != nil }
        let ranks = try nodeRanks(graph: graph, nodeIds: nodeIds, edges: ownEdges)

        var ordering = RankOrdering(
            ranks: numbering.ids.map { ranks[$0] ?? 0 }, nodeOrder: graph.nodeOrder,
            numbering: numbering
        )
        try ordering.addEdges(ownEdges)
        let passes = config.flowchart.orderPasses
        let rankNodes = try ordering.orderedRanks(passes: passes)
        let ids = ordering.numbering.ids
        let isHorizontal = graph.direction.isHorizontal

        placeAlongDirection(
            rankNodes, ids: ids, isHorizontal: isHorizontal, rankSpacing: config.rankSpacing,
            nodes: &nodes
        )
        var placement = CrossPlacement(
            rankNodes: rankNodes, links: ordering.links, nodes: ids.map { nodes[$0] },
            isHorizontal: isHorizontal, nodeSpacing: config.nodeSpacing
        )
        try placement.placeRanks(passes: passes)
        for (id, center) in zip(ids, placement.centers) {
            guard let center, var node = nodes[id] else { continue }
            if isHorizontal {
                node.y = center - node.height / 2
            } else {
                node.x = center - node.width / 2
            }
            nodes[id] = node
        }
    }

    /// Put each rank after the deepest node of the rank before it.
    private static func placeAlongDirection(
        _ rankNodes: [[Int]], ids: [String], isHorizontal: Bool, rankSpacing: Float,
        nodes: inout SortedMap<String, NodeLayout>
    ) {
        var cursor: Float = 0
        for bucket in rankNodes {
            var depth: Float = 0
            for number in bucket {
                guard var node = nodes[ids[number]] else { continue }
                if isHorizontal {
                    node.x = cursor
                    depth = Float.maximum(depth, node.width)
                } else {
                    node.y = cursor
                    depth = Float.maximum(depth, node.height)
                }
                nodes[ids[number]] = node
            }
            if depth > 0 { cursor += depth + rankSpacing }
        }
    }

    // MARK: Ranks

    /// The rank of every node, by id.
    private static func nodeRanks(
        graph: Graph, nodeIds: [String], edges: [Edge]
    ) throws -> [String: Int] {
        var ranks = try Ranking.computeRanksSubset(
            nodeIds: nodeIds,
            edges: Ranking.rankEdgesForManualLayout(
                kind: graph.kind, nodeIds: nodeIds, edges: edges
            ),
            nodeOrder: graph.nodeOrder
        )
        if graph.kind == .class {
            try lowerClassesOutsideHierarchy(&ranks, nodeIds: nodeIds, edges: edges)
        }
        return ranks
    }

    /// Move classes without an inheritance edge down to the mean rank of their
    /// neighbours, and below the top of the inheritance tree.
    private static func lowerClassesOutsideHierarchy(
        _ ranks: inout [String: Int], nodeIds: [String], edges: [Edge]
    ) throws {
        var hierarchy: Set<String> = []
        for edge in edges
        where edge.arrowStartKind == .openTriangle || edge.arrowEndKind == .openTriangle {
            hierarchy.insert(edge.from)
            hierarchy.insert(edge.to)
        }
        guard let top = hierarchy.compactMap({ ranks[$0] }).min() else { return }

        let numbering = NodeNumbering(nodeIds)
        let oldRanks = numbering.ids.map { ranks[$0] ?? 0 }
        let links = edges.compactMap(numbering.numberedEdge)
        for (number, id) in numbering.ids.enumerated() where !hierarchy.contains(id) {
            try Task.checkCancellation()
            var sum: Float = 0
            var count = 0
            for link in links where link.from == number || link.to == number {
                sum += Float(oldRanks[link.from == number ? link.to : link.from])
                count += 1
            }
            guard count > 0 else { continue }
            let mean = Int(Float.maximum((sum / Float(count)).rounded(), 0))
            ranks[id] = max(oldRanks[number], mean, top + 1)
        }
    }
}
