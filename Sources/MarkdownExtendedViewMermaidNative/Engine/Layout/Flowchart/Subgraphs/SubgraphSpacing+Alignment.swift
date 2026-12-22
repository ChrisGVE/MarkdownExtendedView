// SubgraphSpacing+Alignment.swift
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
extension SubgraphSpacing {

    // MARK: Subgraphs without edges between them

    /// Line up the top-level subgraphs on the cross axis when no edge joins two of them.
    ///
    /// They have to hold all nodes of the diagram, and to follow each other along the
    /// main axis without overlap. Otherwise nothing moves.
    static func alignDisconnectedTopLevelSubgraphs(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>
    ) throws {
        guard graph.kind == .flowchart, graph.subgraphs.count >= 2 else { return }
        let topLevel = try SubgraphTree.topLevelSubgraphIndices(graph)
        guard topLevel.count >= 2 else { return }

        // The members of each subgraph, and the node that stands for it.
        var members: [Int: [String]] = [:]
        var groupOf: [String: Int] = [:]
        for index in topLevel {
            let subgraph = graph.subgraphs[index]
            let anchorId = Subgraphs.subgraphAnchorId(subgraph, nodes: nodes)
            let ids = subgraph.nodes + [anchorId].compactMap { $0 }
            for id in ids {
                if groupOf[id] != nil { return }
                groupOf[id] = index
            }
            if !subgraph.nodes.isEmpty { members[index] = ids }
        }
        guard groupOf.count == graph.nodes.count,
              !hasEdgeBetweenGroups(graph.edges, groupOf: groupOf)
        else { return }

        var placed = topLevel.compactMap { index in
            MemberBounds(of: members[index] ?? [], in: nodes).map {
                PlacedSubgraph(index: index, bounds: $0)
            }
        }
        guard placed.count >= 2 else { return }
        let alongX = graph.direction.isHorizontal
        sortByStart(&placed, alongX: alongX)
        let overlap = zip(placed, placed.dropFirst()).contains { previous, next in
            next.bounds.span(alongX: alongX).min < previous.bounds.span(alongX: alongX).max
        }
        if overlap { return }

        let target = placed.reduce(Float.greatestFiniteMagnitude) {
            Float.minimum($0, $1.bounds.span(alongX: !alongX).min)
        }
        for group in placed {
            let offset = target - group.bounds.span(alongX: !alongX).min
            if abs(offset) < 0.5 { continue }
            nodes.move(members[group.index] ?? [], by: offset, alongX: !alongX)
        }
    }

    // MARK: Subgraphs with a single edge in

    /// Center the entry of a subgraph on the node that leads to it.
    ///
    /// This applies to a top-level subgraph that is ranked across the direction of the
    /// diagram, and whose only edge from or to the outside ends at its first rank. The
    /// whole subgraph moves, but only by a short distance.
    static func alignSingleEntryTopLevelSubgraphs(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig
    ) throws {
        guard graph.kind == .flowchart, !graph.subgraphs.isEmpty else { return }
        let alongX = !graph.direction.isHorizontal
        let limit = Float.maximum(config.nodeSpacing * 0.75, 10)

        for index in try SubgraphTree.topLevelSubgraphIndices(graph) {
            try Task.checkCancellation()
            let subgraph = graph.subgraphs[index]
            guard !subgraph.isRegion,
                  (subgraph.direction ?? graph.direction).isHorizontal == alongX,
                  let entry = singleEntry(of: subgraph, edges: graph.edges),
                  let source = nodes[entry.from], let target = nodes[entry.to],
                  let bounds = MemberBounds(of: subgraph.nodes, in: nodes)
            else { continue }

            let offset = center(of: source, alongX: alongX) - center(of: target, alongX: alongX)
            if abs(offset) < 0.5 || abs(offset) > limit { continue }
            let entryStart = alongX ? target.x : target.y
            guard abs(entryStart - bounds.span(alongX: alongX).min) <= 1 else { continue }

            nodes.move(subgraph.nodes, by: offset, alongX: alongX)
            if let anchorId = Subgraphs.subgraphAnchorId(subgraph, nodes: nodes) {
                nodes.move([anchorId], by: offset, alongX: alongX)
            }
        }
    }

    /// The edge into `subgraph`, when no other edge leads into or out of it.
    private static func singleEntry(of subgraph: Subgraph, edges: [Edge]) -> Edge? {
        let members = Set(subgraph.nodes)
        var entry: Edge?
        for edge in edges {
            let leadsInside = members.contains(edge.to)
            if members.contains(edge.from) == leadsInside { continue }
            if !leadsInside || entry != nil { return nil }
            entry = edge
        }
        return entry
    }

    private static func center(of node: NodeLayout, alongX: Bool) -> Float {
        alongX ? node.x + node.width * 0.5 : node.y + node.height * 0.5
    }

    // MARK: Diagrams without subgraphs

    /// Place the parts of a diagram that no edge joins one after the other along the
    /// main axis, all starting at the same place on the cross axis.
    ///
    /// Hidden nodes do not count and stay in place.
    static func alignDisconnectedComponents(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig
    ) throws {
        guard graph.kind == .flowchart, graph.subgraphs.isEmpty else { return }
        let alongX = graph.direction.isHorizontal
        let components = try components(
            of: nodes.filter { !$0.value.hidden }.map(\.key), edges: graph.edges
        )
        let placed = components.enumerated()
            .compactMap { position, ids in
                MemberBounds(of: ids, in: nodes).map { (position: position, bounds: $0) }
            }
            .sorted {
                MemberBounds.isBefore(
                    ($0.bounds.span(alongX: alongX).min, $0.position),
                    ($1.bounds.span(alongX: alongX).min, $1.position)
                )
            }
        guard placed.count >= 2 else { return }

        let crossStart = placed.reduce(Float.greatestFiniteMagnitude) {
            Float.minimum($0, $1.bounds.span(alongX: !alongX).min)
        }
        var cursor = placed.reduce(Float.greatestFiniteMagnitude) {
            Float.minimum($0, $1.bounds.span(alongX: alongX).min)
        }
        let spacing = Float.maximum(config.nodeSpacing, LayoutConstants.minNodeSpacingFloor)
        for (position, bounds) in placed {
            let ids = components[position]
            nodes.move(ids, by: cursor - bounds.span(alongX: alongX).min, alongX: alongX)
            nodes.move(ids, by: crossStart - bounds.span(alongX: !alongX).min, alongX: !alongX)
            cursor += Float.maximum(bounds.extent(alongX: alongX), 1) + spacing
        }
    }

    /// The nodes of `ids` in groups that edges connect.
    ///
    /// The groups are in the order in which their first nodes appear in `ids`.
    private static func components(of ids: [String], edges: [Edge]) throws -> [[String]] {
        let numbering = NodeNumbering(ids)
        let adjacency = NodeAdjacency(
            nodeCount: numbering.count, links: edges.compactMap(numbering.numberedEdge)
        )
        var isVisited = [Bool](repeating: false, count: numbering.count)
        var components: [[String]] = []
        for start in 0..<numbering.count where !isVisited[start] {
            try Task.checkCancellation()
            isVisited[start] = true
            var stack = [start]
            var component: [String] = []
            while let node = stack.popLast() {
                component.append(numbering.ids[node])
                for next in adjacency.outgoing[node] + adjacency.incoming[node]
                where !isVisited[next] {
                    isVisited[next] = true
                    stack.append(next)
                }
            }
            components.append(component)
        }
        return components
    }
}
