// Subgraphs+StateLayouts.swift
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

    /// Rank the members of the composite states, inner ones first.
    ///
    /// A composite state is a member of the state around it. While that one is ranked,
    /// the member gets the size of its own content; the content then follows it to its
    /// new place.
    ///
    /// - Parameter skipping: subgraphs to leave alone, by index.
    static func applyStateSubgraphLayouts(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig,
        skipping: Set<Int>
    ) throws {
        let memberIds = graph.subgraphs.map { Set($0.nodes) }
        let depths = try compositeDepths(graph, memberIds: memberIds)
        let order = depths.indices.sorted { (-depths[$0], $0) < (-depths[$1], $1) }

        var contents = [LayoutRect?](repeating: nil, count: graph.subgraphs.count)
        for index in order
        where !skipping.contains(index) && graph.subgraphs[index].nodes.count > 1 {
            try Task.checkCancellation()
            let inner = contents.enumerated().compactMap { inner, content in
                content.flatMap {
                    InnerState(graph.subgraphs[inner], content: $0, members: memberIds[index])
                }
            }
            contents[index] = try layoutState(
                graph.subgraphs[index], inner: inner, graph: graph, nodes: &nodes, config: config
            )
        }
    }

    /// A composite state that is a member of the one being ranked.
    private struct InnerState {
        var subgraph: Subgraph
        /// Where the content was when it was ranked, with a margin at the right and at
        /// the bottom.
        var content: LayoutRect
        /// The member that stands for the state.
        var anchorId: String

        /// `nil` when neither the id nor the label is one of `members`.
        init?(_ subgraph: Subgraph, content: LayoutRect, members: Set<String>) {
            let id = subgraph.id ?? ""
            if members.contains(id) {
                anchorId = id
            } else if members.contains(subgraph.label) {
                anchorId = subgraph.label
            } else {
                return nil
            }
            self.subgraph = subgraph
            self.content = content
        }

        func isNamed(_ id: String) -> Bool {
            id == subgraph.id ?? "" || id == subgraph.label
        }
    }

    /// The number of composite states around each one, by the names of the members.
    ///
    /// States that are members of each other get a number larger than any other.
    private static func compositeDepths(
        _ graph: Graph, memberIds: [Set<String>]
    ) throws -> [Int] {
        let count = graph.subgraphs.count
        var parents = [Int?](repeating: nil, count: count)
        for outer in 0..<count {
            try Task.checkCancellation()
            for inner in 0..<count where inner != outer && parents[inner] == nil {
                let subgraph = graph.subgraphs[inner]
                if memberIds[outer].contains(subgraph.id ?? "")
                    || memberIds[outer].contains(subgraph.label) {
                    parents[inner] = outer
                }
            }
        }
        return parents.indices.map { index in
            var depth = 0
            var current = index
            while depth <= count, let parent = parents[current] {
                depth += 1
                current = parent
            }
            return depth
        }
    }

    /// Rank the members of `state`, and return the area that its content then covers.
    private static func layoutState(
        _ state: Subgraph, inner: [InnerState], graph: Graph,
        nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig
    ) throws -> LayoutRect? {
        guard let old = MemberBounds(of: state.nodes, in: nodes) else { return nil }
        let ownSizes = giveContentSizes(to: state, inner: inner, nodes: &nodes)
        RankPositions.assignPositions(
            nodeIds: state.nodes,
            ranks: try Ranking.computeRanksSubset(
                nodeIds: state.nodes, edges: graph.edges, nodeOrder: graph.nodeOrder
            ),
            direction: graph.direction, config: config, nodes: &nodes,
            origin: LayoutPoint(x: old.minX, y: old.minY)
        )

        // Leave room for the title of `state` above the box of an inner state.
        let top = old.minY + Float.maximum(config.nodeSpacing * 0.4, 20)
        for (id, _) in ownSizes {
            if let node = nodes[id], node.y < top { nodes[id]?.y = top }
        }
        for (id, size) in ownSizes {
            guard var node = nodes[id] else { continue }
            node.width = size.width
            node.height = size.height
            nodes[id] = node
        }
        for state in inner { moveContent(of: state, nodes: &nodes) }
        return contentArea(of: state, inner: inner, nodes: nodes, margin: config.nodeSpacing)
    }

    /// Give the members that stand for composite states the size of their content.
    ///
    /// - Returns: the sizes they had, by id. Two states can have the same name. The
    ///   member then takes the size of each in turn, and is listed for each with the
    ///   size it had before.
    private static func giveContentSizes(
        to state: Subgraph, inner: [InnerState], nodes: inout SortedMap<String, NodeLayout>
    ) -> [(id: String, size: (width: Float, height: Float))] {
        var ownSizes: [(id: String, size: (width: Float, height: Float))] = []
        for id in state.nodes {
            for inner in inner where inner.isNamed(id) {
                guard var node = nodes[id] else { continue }
                ownSizes.append((id, (node.width, node.height)))
                node.width = inner.content.width
                node.height = inner.content.height
                nodes[id] = node
            }
        }
        return ownSizes
    }

    /// Move the content of `state` along with the member that stands for it.
    private static func moveContent(
        of state: InnerState, nodes: inout SortedMap<String, NodeLayout>
    ) {
        guard let anchor = nodes[state.anchorId] else { return }
        let offsetX = anchor.x - state.content.x
        let offsetY = anchor.y - state.content.y
        if abs(offsetX) > 0.01 || abs(offsetY) > 0.01 {
            nodes.move(state.subgraph.nodes, by: offsetX, alongX: true)
            nodes.move(state.subgraph.nodes, by: offsetY, alongX: false)
        }
    }

    /// The area of the members of `state` and of the states among them.
    private static func contentArea(
        of state: Subgraph, inner: [InnerState], nodes: SortedMap<String, NodeLayout>,
        margin: Float
    ) -> LayoutRect? {
        var bounds = MemberBounds()
        for id in state.nodes + inner.flatMap(\.subgraph.nodes) {
            if let node = nodes[id] { bounds.include(node) }
        }
        if bounds.isEmpty { return nil }
        return LayoutRect(
            x: bounds.minX, y: bounds.minY, width: bounds.width + margin,
            height: bounds.height + margin
        )
    }
}
