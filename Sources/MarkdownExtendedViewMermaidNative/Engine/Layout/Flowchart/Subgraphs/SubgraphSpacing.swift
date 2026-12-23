// SubgraphSpacing.swift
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
/// Keeps the subgraphs of a flowchart apart, and lines them up.
///
/// These passes run after the nodes have a position. They move the members of whole
/// subgraphs, or of whole components in a diagram without subgraphs.
enum SubgraphSpacing {

    /// Run all passes as `applyCleanupPasses` does, and check the result of a diagram with
    /// subgraphs in a debug build.
    ///
    /// The layout of a diagram does without the check, which fails for sources that are
    /// drawn nevertheless.
    static func applyFlowchartNodeLayoutCleanup(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws {
        try applyCleanupPasses(graph, nodes: &nodes, theme: theme, config: config)
        guard !graph.subgraphs.isEmpty else { return }
        try debugAssertFlowchartNodeLayoutInvariants(graph, nodes: nodes)
    }

    /// Run all passes, in their order. Other kinds than flowcharts are left alone.
    static func applyCleanupPasses(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws {
        guard graph.kind == .flowchart else { return }
        try compressLinearSubgraphs(graph, nodes: &nodes, config: config)
        if graph.subgraphs.isEmpty {
            try alignDisconnectedComponents(graph, nodes: &nodes, config: config)
            return
        }
        try enforceTopLevelSubgraphGap(graph, nodes: &nodes, theme: theme, config: config)
        try separateSiblingSubgraphs(graph, nodes: &nodes, theme: theme, config: config)
        try alignSingleEntryTopLevelSubgraphs(graph, nodes: &nodes, config: config)
        try alignDisconnectedTopLevelSubgraphs(graph, nodes: &nodes)
    }

    // MARK: Chains

    /// Close the gaps in every subgraph whose members form a single chain.
    static func compressLinearSubgraphs(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig
    ) throws {
        guard graph.kind == .flowchart else { return }
        let gap = config.flowchart.autoSpacing.minSpacing
        let alongX = graph.direction.isHorizontal
        for subgraph in graph.subgraphs where subgraph.nodes.count >= 3 {
            try Task.checkCancellation()
            guard let chain = chain(of: subgraph, edges: graph.edges) else { continue }
            var cursor = MemberBounds(of: chain, in: nodes)?.span(alongX: alongX).min ?? 0
            for id in chain {
                guard var node = nodes[id] else { continue }
                if alongX {
                    node.x = cursor
                    cursor += node.width + gap
                } else {
                    node.y = cursor
                    cursor += node.height + gap
                }
                nodes[id] = node
            }
        }
    }

    /// The members of `subgraph` from the first to the last of the chain they form, or
    /// `nil` when they form none.
    private static func chain(of subgraph: Subgraph, edges: [Edge]) -> [String]? {
        let numbering = NodeNumbering(subgraph.nodes)
        guard numbering.count == subgraph.nodes.count else { return nil }
        let links = edges.compactMap(numbering.numberedEdge)
        guard links.count + 1 == numbering.count else { return nil }

        var next = [Int?](repeating: nil, count: numbering.count)
        var hasPrevious = [Bool](repeating: false, count: numbering.count)
        for link in links {
            if next[link.from] != nil || hasPrevious[link.to] { return nil }
            next[link.from] = link.to
            hasPrevious[link.to] = true
        }
        // No node has two edges in or out, so with one edge less than nodes there is
        // exactly one start, unless some of the nodes form a circle.
        var current = hasPrevious.firstIndex(of: false)
        var chain: [String] = []
        while let node = current {
            chain.append(numbering.ids[node])
            current = next[node]
        }
        return chain.count == numbering.count ? chain : nil
    }

    // MARK: Top-level subgraphs

    /// A subgraph and the area it takes, by index into `Graph.subgraphs`.
    struct PlacedSubgraph {
        var index: Int
        var bounds: MemberBounds
    }

    /// Whether a node is a member of two of the subgraphs, or twice of one.
    static func shareMembers(_ indices: [Int], graph: Graph) -> Bool {
        var seen: Set<String> = []
        return indices.contains { index in
            graph.subgraphs[index].nodes.contains { !seen.insert($0).inserted }
        }
    }

    /// Whether an edge joins two different groups of `groupOf`.
    static func hasEdgeBetweenGroups(_ edges: [Edge], groupOf: [String: Int]) -> Bool {
        edges.contains { edge in
            guard let from = groupOf[edge.from], let to = groupOf[edge.to] else { return false }
            return from != to
        }
    }

    /// Move top-level subgraphs apart along the main axis until each starts a fixed
    /// distance after the one before.
    ///
    /// This happens only when an edge joins two of them and they share no member.
    static func enforceTopLevelSubgraphGap(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws {
        guard graph.kind == .flowchart, graph.subgraphs.count >= 2 else { return }
        let topLevel = try SubgraphTree.topLevelSubgraphIndices(graph)
        guard topLevel.count >= 2, !shareMembers(topLevel, graph: graph) else { return }
        var groupOf: [String: Int] = [:]
        for index in topLevel {
            for id in graph.subgraphs[index].nodes { groupOf[id] = index }
        }
        guard hasEdgeBetweenGroups(graph.edges, groupOf: groupOf) else { return }

        let alongX = graph.direction.isHorizontal
        var placed: [PlacedSubgraph] = []
        var mainPadding: Float = 0
        for index in topLevel where !graph.subgraphs[index].isRegion {
            try Task.checkCancellation()
            let subgraph = graph.subgraphs[index]
            guard let bounds = MemberBounds(of: subgraph.nodes, in: nodes) else { continue }
            let padding = Subgraphs.subgraphPadding(
                subgraph, graph: graph, theme: theme, config: config
            )
            mainPadding = Float.maximum(mainPadding, alongX ? padding.x : padding.bottom)
            placed.append(PlacedSubgraph(index: index, bounds: bounds.padded(by: padding)))
        }
        guard placed.count >= 2 else { return }
        sortByStart(&placed, alongX: alongX)

        let gap = Float.maximum(
            config.nodeSpacing * LayoutConstants.subgraphDesiredGapRatio, mainPadding * 2
        )
        var previousEnd: Float?
        for group in placed {
            let span = group.bounds.span(alongX: alongX)
            var offset: Float = 0
            if let previousEnd, span.min < previousEnd + gap {
                offset = previousEnd + gap - span.min
                nodes.move(graph.subgraphs[group.index].nodes, by: offset, alongX: alongX)
            }
            previousEnd = span.max + offset
        }
    }

    /// Sort by where the areas start on an axis. Equal ones keep the order of the source.
    static func sortByStart(_ placed: inout [PlacedSubgraph], alongX: Bool) {
        placed.sort {
            MemberBounds.isBefore(
                ($0.bounds.span(alongX: alongX).min, $0.index),
                ($1.bounds.span(alongX: alongX).min, $1.index)
            )
        }
    }
}
