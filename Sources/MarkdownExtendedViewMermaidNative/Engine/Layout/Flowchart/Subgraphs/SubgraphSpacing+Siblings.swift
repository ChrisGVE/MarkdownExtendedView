// SubgraphSpacing+Siblings.swift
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

    /// Move subgraphs that would overlap apart, across the direction of the diagram.
    ///
    /// Only subgraphs of which none lies in another are compared. This pass runs for
    /// every kind of diagram.
    static func separateSiblingSubgraphs(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws {
        guard graph.subgraphs.count >= 2 else { return }
        for group in try siblingGroups(graph) {
            var placed: [PlacedSubgraph] = []
            for index in group {
                try Task.checkCancellation()
                let subgraph = graph.subgraphs[index]
                guard let bounds = MemberBounds(of: subgraph.nodes, in: nodes) else { continue }
                let padding = Subgraphs.subgraphPadding(
                    subgraph, graph: graph, theme: theme, config: config
                )
                placed.append(PlacedSubgraph(index: index, bounds: bounds.padded(by: padding)))
            }
            guard placed.count >= 2 else { continue }
            try separate(placed, graph: graph, nodes: &nodes, config: config)
        }
    }

    /// The subgraphs in groups of which no member lies in another. Subgraphs that would
    /// be alone in theirs are left out.
    ///
    /// Each subgraph joins the first group that accepts it. Subgraphs of different
    /// parents can therefore be in the same group.
    private static func siblingGroups(_ graph: Graph) throws -> [[Int]] {
        let tree = try SubgraphTree(graph)
        var isAssigned = [Bool](repeating: false, count: graph.subgraphs.count)
        var groups: [[Int]] = []
        for first in graph.subgraphs.indices where !isAssigned[first] {
            try Task.checkCancellation()
            var group = [first]
            for candidate in graph.subgraphs.indices.dropFirst(first + 1)
            where !isAssigned[candidate]
                && group.allSatisfy({ tree.areSiblings(candidate, $0) }) {
                group.append(candidate)
                isAssigned[candidate] = true
            }
            if group.count > 1 { groups.append(group) }
        }
        return groups
    }

    /// Place the subgraphs one by one, each beside the ones it would overlap.
    ///
    /// The areas are those before the first move, even where two groups share nodes.
    /// A distance that is still needed after an earlier shift replaces that shift only
    /// if it is larger, and is not added to it. Overlaps can therefore remain.
    private static func separate(
        _ group: [PlacedSubgraph], graph: Graph, nodes: inout SortedMap<String, NodeLayout>,
        config: LayoutConfig
    ) throws {
        let alongX = !graph.direction.isHorizontal
        var group = group
        sortByStart(&group, alongX: alongX)
        let gap = Float.maximum(config.nodeSpacing, 8)

        var placed: [MemberBounds] = []
        for var subgraph in group {
            try Task.checkCancellation()
            let main = subgraph.bounds.span(alongX: !alongX)
            let span = subgraph.bounds.span(alongX: alongX)
            var shift: Float = 0
            for other in placed where overlap(main, other.span(alongX: !alongX)) {
                let shifted = (min: span.min + shift, max: span.max + shift)
                let otherSpan = other.span(alongX: alongX)
                if overlap(shifted, otherSpan) {
                    let needed = otherSpan.max + gap - shifted.min
                    if needed > shift { shift = needed }
                }
            }
            if shift > 0 {
                nodes.move(graph.subgraphs[subgraph.index].nodes, by: shift, alongX: alongX)
            }
            subgraph.bounds.move(by: shift, alongX: alongX)
            placed.append(subgraph.bounds)
        }
    }

    /// Whether two stretches of an axis have more than an end in common.
    private static func overlap(
        _ first: (min: Float, max: Float), _ second: (min: Float, max: Float)
    ) -> Bool {
        first.min < second.max && second.min < first.max
    }
}
