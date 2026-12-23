// RankedNodes.swift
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

/// The nodes that are arranged in ranks, and the edges that decide their ranks.
///
/// A subgraph at which edges end takes part as one node of the size of its box. Its
/// members are arranged on their own.
struct RankedNodes {
    /// The nodes to arrange, in the order of the source.
    let nodeIds: [String]
    /// The edges of the graph, by the same index. An end at a subgraph that has no box
    /// among `nodeIds` is moved to one of the members.
    let edges: [Edge]
    /// The subgraphs that take part as one node, by the id of the node.
    let anchorInfo: [String: SubgraphAnchorInfo]
    /// The same subgraphs, by index.
    let anchoredIndices: Set<Int>

    /// Hides the nodes that stand for subgraphs, and gives them the size of the box that
    /// the subgraph needs.
    init(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws {
        let anchorIds = Subgraphs.markSubgraphAnchorNodesHidden(graph, nodes: &nodes)
        anchorInfo = try Subgraphs.applySubgraphAnchorSizes(
            graph, nodes: &nodes, theme: theme, config: config
        )
        anchoredIndices = Set(anchorInfo.values.map(\.subgraphIndex))

        let members = Set(anchoredIndices.flatMap { graph.subgraphs[$0].nodes })
        nodeIds = graph.nodes.keys.enumerated()
            .filter { !members.contains($0.element) }
            .sorted {
                (graph.nodeOrder[$0.element] ?? .max, $0.offset)
                    < (graph.nodeOrder[$1.element] ?? .max, $1.offset)
            }
            .map(\.element)

        var redirects: [String: String] = [:]
        for (index, subgraph) in graph.subgraphs.enumerated()
        where !anchoredIndices.contains(index) {
            try Task.checkCancellation()
            guard let anchorId = Subgraphs.subgraphAnchorId(subgraph, nodes: nodes),
                  let member = Subgraphs.pickSubgraphAnchorChild(
                      subgraph, graph: graph, anchorIds: anchorIds
                  ), member != anchorId
            else { continue }
            redirects[anchorId] = member
        }
        edges = graph.edges.map { edge in
            var edge = edge
            edge.from = redirects[edge.from] ?? edge.from
            edge.to = redirects[edge.to] ?? edge.to
            return edge
        }
    }
}
