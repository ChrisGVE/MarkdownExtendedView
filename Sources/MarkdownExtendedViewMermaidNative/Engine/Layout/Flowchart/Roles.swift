// Roles.swift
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

/// What an edge does in a flowchart, as far as its route and label are concerned.
struct FlowchartEdgeRole: Equatable, Sendable {
    /// Both ends are on a common cycle.
    var isCycleEdge = false
    /// The edge does not lead to a later rank.
    var isBackEdge = false
    /// The two ends are not members of the same subgraphs.
    var crossesSubgraphBoundary = false
    var hasCenterLabel = false
    var hasEndpointLabel = false
}

/// Finds the role of every edge.
enum FlowchartRoles {

    /// The role of each edge of `graph`, by index into `graph.edges`.
    static func classifyEdgeRoles(_ graph: Graph) throws -> [FlowchartEdgeRole] {
        guard !graph.edges.isEmpty else { return [] }

        let ranks = try Ranking.computeRanksSubset(
            nodeIds: graph.nodes.keys, edges: graph.edges, nodeOrder: graph.nodeOrder
        )
        let components = try nodeToComponent(graph)
        let memberships = nodeSubgraphMemberships(graph)

        return graph.edges.map { edge in
            var role = FlowchartEdgeRole()
            role.isCycleEdge = edge.from == edge.to
            if let from = components[edge.from], from == components[edge.to] {
                role.isCycleEdge = true
            }
            if let from = ranks[edge.from], let to = ranks[edge.to] {
                role.isBackEdge = to <= from
            }
            role.crossesSubgraphBoundary = memberships[edge.from] != memberships[edge.to]
            role.hasCenterLabel = hasText(edge.label)
            role.hasEndpointLabel = hasText(edge.startLabel) || hasText(edge.endLabel)
            return role
        }
    }

    /// Whether a label has anything but whitespace.
    private static func hasText(_ label: String?) -> Bool {
        label?.unicodeScalars.contains { !$0.isSpace } ?? false
    }

    /// The indexes of the subgraphs that list each node as a member.
    private static func nodeSubgraphMemberships(_ graph: Graph) -> [String: [Int]] {
        var memberships: [String: [Int]] = [:]
        for (index, subgraph) in graph.subgraphs.enumerated() {
            for id in subgraph.nodes where memberships[id]?.last != index {
                memberships[id, default: []].append(index)
            }
        }
        return memberships
    }

    /// The number of the strongly connected component of each node.
    ///
    /// Edges to ids that are not nodes of the graph count here, while they do not
    /// for ranks. Such an id has a component when it is connected to a node.
    private static func nodeToComponent(_ graph: Graph) throws -> [String: Int] {
        var numbering = NodeNumbering(graph.nodes.keys)
        let roots = Array(numbering.ids.indices)
        for edge in graph.edges {
            numbering.number(for: edge.from)
            numbering.number(for: edge.to)
        }
        let components = try Ranking.stronglyConnectedComponents(
            roots: roots,
            adjacency: NodeAdjacency(
                nodeCount: numbering.count, links: graph.edges.compactMap(numbering.numberedEdge)
            )
        )
        var componentOf: [String: Int] = [:]
        for (index, component) in components.enumerated() {
            for node in component { componentOf[numbering.ids[node]] = index }
        }
        return componentOf
    }
}
