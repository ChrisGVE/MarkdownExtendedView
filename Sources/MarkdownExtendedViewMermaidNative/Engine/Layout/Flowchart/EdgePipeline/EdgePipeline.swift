// EdgePipeline.swift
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

/// Routes the edges of a flowchart, class, state or entity-relationship diagram whose
/// nodes have their places.
///
/// The work is done in this order:
///
/// 1. `PortAssignment` chooses the side and the position at which each edge touches
///    its two nodes.
/// 2. `EdgeLaneAssignments` moves edges apart that would share a line.
/// 3. `RouteOrder` decides which edges come first, as each one avoids those before it.
/// 4. `EdgeRouting` finds the paths and keeps room for the labels.
/// 5. `PostRoute` tidies the paths and builds the edges of the layout.
enum EdgePipeline {
    /// What the edges are routed from.
    struct Input: Sendable {
        var graph: Graph
        /// Every node of the graph, placed.
        var nodes: SortedMap<String, NodeLayout>
        var subgraphs: [SubgraphLayout]
        /// The settings after the adjustments that depend on the diagram.
        var config: LayoutConfig
        /// Number of nodes that were arranged in ranks. Members of a subgraph that
        /// was laid out on its own are not among them.
        var layoutNodeCount: Int
        /// The measured labels by index into `Graph.edges`, in the middle of an edge,
        /// at its start and at its end.
        var labels: [TextBlock?]
        var startLabels: [TextBlock?]
        var endLabels: [TextBlock?]
        /// Whether the graph is so small that simple paths will do.
        var isTinyGraph: Bool
    }

    /// The edges of the layout, in the order of `Graph.edges`.
    ///
    /// The anchors of the start and end labels are left for the label placement. An
    /// edge to an id without a node gets no points.
    ///
    /// - Throws: `CancellationError` when the task is cancelled.
    static func buildRoutedEdges(_ input: Input) throws -> [EdgeLayout] {
        let ends = try EdgeEnds.resolve(input)
        let ports = try PortAssignment.assignPorts(input, ends: ends)
        let lanes = try EdgeLaneAssignments.planEdgeLanes(
            graph: input.graph, ends: ends, config: input.config
        )
        let order = RouteOrder.routeOrder(
            graph: input.graph, ends: ends, layoutNodeCount: input.layoutNodeCount
        )
        var routing = try EdgeRouting(input, ends: ends, ports: ports, lanes: lanes)
        try routing.routeEdges(in: order)
        try routing.tidyPaths()
        return PostRoute.buildEdgeLayouts(
            input, routedPoints: routing.paths, labelAnchors: routing.labels.anchors
        )
    }
}

extension Array where Element == TextBlock? {
    /// The label of the edge at `index`; `nil` when the list has no entry for it.
    func label(at index: Int) -> TextBlock? {
        indices.contains(index) ? self[index] : nil
    }
}
