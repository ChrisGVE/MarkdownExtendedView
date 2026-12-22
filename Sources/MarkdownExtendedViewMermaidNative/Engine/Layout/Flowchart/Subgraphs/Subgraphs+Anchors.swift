// Subgraphs+Anchors.swift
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
/// A subgraph that takes part in the ranking as one node.
struct SubgraphAnchorInfo: Equatable {
    /// Index into `Graph.subgraphs`.
    var subgraphIndex: Int
    /// Distance from the left side of the node to the members.
    var paddingX: Float
    /// Distance from the top of the node to the members.
    var topPadding: Float
}

/// The node that stands for a subgraph.
///
/// An edge can end at a subgraph. The source then names it like a node, and the
/// parser makes one. This anchor node is hidden. It is ranked in place of the members,
/// at the size of their box, and the members are put on it afterwards.
extension Subgraphs {

    /// The id of the node that stands for `subgraph`: the one with its id, or else the
    /// one with its label. A member does not stand for its own subgraph.
    static func subgraphAnchorId(
        _ subgraph: Subgraph, nodes: SortedMap<String, NodeLayout>
    ) -> String? {
        for candidate in [subgraph.id, subgraph.label] {
            if let candidate, nodes.contains(candidate), !subgraph.nodes.contains(candidate) {
                return candidate
            }
        }
        return nil
    }

    /// Hide every node that stands for a subgraph, and return their ids.
    static func markSubgraphAnchorNodesHidden(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>
    ) -> Set<String> {
        var anchorIds: Set<String> = []
        for subgraph in graph.subgraphs {
            guard let anchorId = subgraphAnchorId(subgraph, nodes: nodes) else { continue }
            anchorIds.insert(anchorId)
            nodes[anchorId]?.hidden = true
        }
        return anchorIds
    }

    /// The member at which an edge to `subgraph` ends when no box stands for it: the
    /// first one in the source, if possible not an anchor of another subgraph.
    static func pickSubgraphAnchorChild(
        _ subgraph: Subgraph, graph: Graph, anchorIds: Set<String>
    ) -> String? {
        var candidates = subgraph.nodes.filter { !anchorIds.contains($0) }
        if candidates.isEmpty { candidates = subgraph.nodes }
        return candidates.enumerated().min {
            (graph.nodeOrder[$0.element] ?? .max, $0.offset)
                < (graph.nodeOrder[$1.element] ?? .max, $1.offset)
        }?.element
    }

    // MARK: Size

    /// Give each anchor node the size that its subgraph will need.
    ///
    /// - Returns: the subgraphs with such a node, by the id of the node.
    static func applySubgraphAnchorSizes(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws -> [String: SubgraphAnchorInfo] {
        var anchors: [String: SubgraphAnchorInfo] = [:]
        for (index, subgraph) in graph.subgraphs.enumerated() {
            try Task.checkCancellation()
            guard !subgraph.isRegion, !subgraph.nodes.isEmpty,
                  let anchorId = subgraphAnchorId(subgraph, nodes: nodes),
                  graph.kind == .flowchart || graph.kind == .state
                      || !hasEdgeOutside(subgraph, anchorId: anchorId, graph: graph),
                  let box = try estimateSubgraphBoxSize(
                      subgraph, graph: graph, nodes: nodes, theme: theme, config: config
                  )
            else { continue }
            if var anchor = nodes[anchorId] {
                anchor.width = box.width
                anchor.height = box.height
                nodes[anchorId] = anchor
            }
            anchors[anchorId] = SubgraphAnchorInfo(
                subgraphIndex: index, paddingX: box.padding.x, topPadding: box.padding.top
            )
        }
        return anchors
    }

    /// Whether an edge ends at the anchor node, or leads into or out of the subgraph.
    private static func hasEdgeOutside(
        _ subgraph: Subgraph, anchorId: String, graph: Graph
    ) -> Bool {
        let members = Set(subgraph.nodes)
        return graph.edges.contains { edge in
            edge.from == anchorId || edge.to == anchorId
                || members.contains(edge.from) != members.contains(edge.to)
        }
    }

    /// The size of the box of `subgraph`, found by placing copies of its members.
    ///
    /// `nil` when none of them exists.
    private static func estimateSubgraphBoxSize(
        _ subgraph: Subgraph, graph: Graph, nodes: SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws -> (width: Float, height: Float, padding: SubgraphPadding)? {
        let placed = try placedMembers(
            of: subgraph, graph: graph, direction: layoutDirection(of: subgraph, graph: graph),
            config: anchoredLayoutConfig(graph, config: config), nodes: nodes
        )
        guard let bounds = MemberBounds(of: subgraph.nodes, in: placed) else { return nil }
        let padding = subgraphPadding(subgraph, graph: graph, theme: theme, config: config)
        return (
            width: bounds.width + padding.x * 2,
            height: bounds.height + padding.bottom + padding.top, padding: padding
        )
    }

    // MARK: Position

    /// Put the members of each subgraph on its anchor node, outer subgraphs first.
    ///
    /// An anchor that is a member of an outer subgraph is therefore in its final place
    /// before its own members are put on it.
    static func alignSubgraphsToAnchorNodes(
        _ graph: Graph, anchorInfo: [String: SubgraphAnchorInfo],
        nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig
    ) throws {
        if anchorInfo.isEmpty { return }
        let depths = try SubgraphTree(graph).depths()
        // No two anchors share a subgraph, so this order is complete.
        let ordered = anchorInfo.filter { graph.subgraphs.indices.contains($1.subgraphIndex) }
            .sorted {
                (depths[$0.value.subgraphIndex], $0.value.subgraphIndex)
                    < (depths[$1.value.subgraphIndex], $1.value.subgraphIndex)
            }
        let localConfig = anchoredLayoutConfig(graph, config: config)
        for (anchorId, info) in ordered {
            try Task.checkCancellation()
            guard let anchor = nodes[anchorId] else { continue }
            let subgraph = graph.subgraphs[info.subgraphIndex]
            let direction = layoutDirection(of: subgraph, graph: graph)
            RankPositions.assignPositions(
                nodeIds: subgraph.nodes,
                ranks: try Ranking.computeRanksSubset(
                    nodeIds: subgraph.nodes, edges: graph.edges, nodeOrder: graph.nodeOrder
                ),
                direction: direction, config: localConfig, nodes: &nodes,
                origin: LayoutPoint(x: anchor.x + info.paddingX, y: anchor.y + info.topPadding)
            )
            mirrorSubgraphNodes(subgraph.nodes, nodes: &nodes, direction: direction)
        }
    }

    /// The direction in which the members of a subgraph with an anchor are ranked.
    ///
    /// The own direction of a composite state is not used.
    private static func layoutDirection(of subgraph: Subgraph, graph: Graph) -> Direction {
        graph.kind == .state ? graph.direction : subgraph.direction ?? graph.direction
    }

    /// `config` with the wider ranks of a flowchart's subgraph that has an anchor.
    private static func anchoredLayoutConfig(_ graph: Graph, config: LayoutConfig) -> LayoutConfig {
        guard graph.kind == .flowchart else { return config }
        var local = config
        local.rankSpacing = config.rankSpacing + LayoutConstants.stateRankSpacingBoost
        return local
    }

    // MARK: After the boxes are known

    /// Shrink each anchor node to a point in the middle of the box of its subgraph.
    ///
    /// `subgraphs` is what `buildSubgraphLayouts` returned. A box is found by its label.
    /// Where several have the same label, the last one counts for all of them.
    static func applySubgraphAnchors(
        _ graph: Graph, subgraphs: [SubgraphLayout], nodes: inout SortedMap<String, NodeLayout>
    ) {
        let boxes = Dictionary(
            subgraphs.enumerated().map { ($0.element.label, $0.offset) }, uniquingKeysWith: { $1 }
        )
        let size: Float = 2
        for subgraph in graph.subgraphs {
            guard let index = boxes[subgraph.label] else { continue }
            let box = subgraphs[index]
            for anchorId in Set([subgraph.id, subgraph.label].compactMap { $0 })
            where !subgraph.nodes.contains(anchorId) {
                guard var node = nodes[anchorId] else { continue }
                node.anchorSubgraph = index
                node.width = size
                node.height = size
                node.x = box.x + box.width / 2 - size / 2
                node.y = box.y + box.height / 2 - size / 2
                nodes[anchorId] = node
            }
        }
    }
}
