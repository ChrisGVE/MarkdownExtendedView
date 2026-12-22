// Ranking.swift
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

/// Assigns the nodes of a graph to ranks, and orders the nodes of each rank.
///
/// The ranks of a graph without cycles are its longest paths. With cycles, each
/// group of nodes on common cycles is ranked by itself first, and the groups are
/// then ranked like single nodes, each as long as its own ranks.
enum Ranking {

    /// The edges that decide the ranks of a flowchart's nodes.
    ///
    /// Dotted edges are left out when the others reach at least half of the nodes,
    /// because they mostly show secondary relations.
    static func rankEdgesForManualLayout(
        kind: DiagramKind, nodeIds: [String], edges: [Edge]
    ) -> [Edge] {
        guard kind == .flowchart, edges.count >= 3 else { return edges }
        let primary = edges.filter { $0.style != .dotted }
        guard !primary.isEmpty else { return edges }

        var covered: Set<String> = []
        for edge in primary {
            covered.insert(edge.from)
            covered.insert(edge.to)
        }
        return covered.count >= (nodeIds.count + 1) / 2 ? primary : edges
    }

    /// The rank of every node of `nodeIds`, counted from 0.
    ///
    /// Only the edges between two of these nodes count. Where the edges leave a
    /// choice, the node that comes first in `nodeOrder` ranks first; a node without
    /// a position there takes its position in `nodeIds`.
    static func computeRanksSubset(
        nodeIds: [String], edges: [Edge], nodeOrder: [String: Int]
    ) throws -> [String: Int] {
        // Numbers follow the byte order of the ids, so that comparing two numbers
        // is comparing the ids.
        let numbering = NodeNumbering(nodeIds.sorted(by: String.isOrderedBefore))
        let links = edges.compactMap(numbering.numberedEdge)
        var orderKeys = [Int](repeating: .max, count: numbering.count)
        for (position, id) in nodeIds.enumerated() {
            guard let node = numbering[id] else { continue }
            orderKeys[node] = nodeOrder[id] ?? position
        }

        let components = try stronglyConnectedComponents(
            roots: nodeIds.compactMap { numbering[$0] },
            adjacency: NodeAdjacency(nodeCount: numbering.count, links: links)
        )
        let componentOf = componentNumbers(components, nodeCount: numbering.count)
        let localRanks = try ranksInsideComponents(
            components, links: links.filter { componentOf[$0.from] == componentOf[$0.to] },
            orderKeys: orderKeys
        )
        let starts = try componentStarts(
            components, links: links.filter { componentOf[$0.from] != componentOf[$0.to] },
            componentOf: componentOf, localRanks: localRanks, orderKeys: orderKeys
        )

        var ranks: [String: Int] = [:]
        for (node, id) in numbering.ids.enumerated() {
            ranks[id] = starts[componentOf[node]] + localRanks[node]
        }
        return ranks
    }

    /// The index of the component of every node. Each node is in one of them.
    private static func componentNumbers(_ components: [[Int]], nodeCount: Int) -> [Int] {
        var componentOf = [Int](repeating: 0, count: nodeCount)
        for (index, component) in components.enumerated() {
            for node in component { componentOf[node] = index }
        }
        return componentOf
    }

    /// The rank of every node counted from the start of its component.
    ///
    /// `links` are the edges inside components.
    private static func ranksInsideComponents(
        _ components: [[Int]], links: [NumberedEdge], orderKeys: [Int]
    ) throws -> [Int] {
        let adjacency = NodeAdjacency(nodeCount: orderKeys.count, links: links)
        var topology = TopologyOrder(adjacency: adjacency, orderKeys: orderKeys)
        var positions = [Int](repeating: 0, count: orderKeys.count)
        var ranks = positions
        for component in components {
            let order = try topology.order(component)
            for (position, node) in order.enumerated() { positions[node] = position }
            // An edge that leads back in this order closes a cycle and is ignored.
            for node in order {
                for next in adjacency.outgoing[node] where positions[next] > positions[node] {
                    ranks[next] = max(ranks[next], ranks[node] + 1)
                }
            }
        }
        return ranks
    }

    /// The rank at which each component starts.
    ///
    /// `links` are the edges between components.
    private static func componentStarts(
        _ components: [[Int]], links: [NumberedEdge], componentOf: [Int],
        localRanks: [Int], orderKeys: [Int]
    ) throws -> [Int] {
        var followers = [[(component: Int, distance: Int)]](repeating: [], count: components.count)
        for link in links {
            followers[componentOf[link.from]].append(
                (componentOf[link.to], localRanks[link.from] + 1 - localRanks[link.to])
            )
        }
        let componentLinks = links.map {
            NumberedEdge(from: componentOf[$0.from], to: componentOf[$0.to])
        }
        var topology = TopologyOrder(
            adjacency: NodeAdjacency(nodeCount: components.count, links: componentLinks),
            orderKeys: components.map { $0.map { orderKeys[$0] }.min() ?? .max }
        )

        var starts = [Int](repeating: 0, count: components.count)
        for component in try topology.order(Array(components.indices)) {
            for follower in followers[component] {
                starts[follower.component] = max(
                    starts[follower.component], starts[component] + follower.distance
                )
            }
        }
        return starts
    }
}
