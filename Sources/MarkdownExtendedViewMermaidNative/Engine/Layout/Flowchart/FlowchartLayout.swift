// FlowchartLayout.swift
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

/// Lays out flowcharts and the kinds that are laid out like them: class, state and
/// entity-relationship diagrams.
enum FlowchartLayout {

    /// Place the nodes of `graph` and route its edges.
    ///
    /// Every edge must lead from a node to a node, see `GraphNormalization`. Labels
    /// have a preliminary position at most.
    static func computeFlowchartLayout(
        _ graph: Graph, theme: Theme, config: LayoutConfig
    ) throws -> Layout {
        var config = FlowchartPolicy.applyInitialConfigHeuristics(graph, config: config)
        var nodes = try measuredNodes(graph, theme: theme, config: config)
        FlowchartPolicy.applyMeasuredSpacingHeuristics(
            graph, theme: theme, config: &config, nodes: nodes
        )
        try Task.checkCancellation()

        let plan = try RankedNodes(graph, nodes: &nodes, theme: theme, config: config)
        try placeNodes(graph, plan: plan, nodes: &nodes, theme: theme, config: config)

        let subgraphs = try Subgraphs.buildSubgraphLayouts(
            graph, nodes: nodes, theme: theme, config: config
        )
        Subgraphs.applySubgraphAnchors(graph, subgraphs: subgraphs, nodes: &nodes)
        let labels = try EdgeLabelBlocks(graph, theme: theme, config: config)
        let edges = try EdgePipeline.buildRoutedEdges(EdgePipeline.Input(
            graph: graph, nodes: nodes, subgraphs: subgraphs, config: config,
            layoutNodeCount: plan.nodeIds.count, labels: labels.center,
            startLabels: labels.start, endLabels: labels.end,
            isTinyGraph: FlowchartPolicy.isTinyGraphLayout(graph)
        ))
        return try GraphFinalization.finalizeGraphLayout(
            graph: graph, nodes: nodes, edges: edges, subgraphs: subgraphs, theme: theme,
            config: config
        )
    }

    /// Give every node its position.
    private static func placeNodes(
        _ graph: Graph, plan: RankedNodes, nodes: inout SortedMap<String, NodeLayout>,
        theme: Theme, config: LayoutConfig
    ) throws {
        try ManualLayout.assignPositionsManual(
            graph: graph, nodeIds: plan.nodeIds, edges: plan.edges, config: config, nodes: &nodes
        )
        try Subgraphs.applySubgraphNodeLayoutPasses(
            graph, nodes: &nodes, config: config, anchoredIndices: plan.anchoredIndices,
            anchorInfo: plan.anchorInfo
        )
        try SubgraphSpacing.applyCleanupPasses(
            graph, nodes: &nodes, theme: theme, config: config
        )
        try VisualObjectives.applyVisualObjectives(
            graph: graph, layoutEdges: plan.edges, nodes: &nodes, theme: theme, config: config
        )
        try Subgraphs.applySubgraphDirectionOverrides(
            graph, nodes: &nodes, config: config, skipping: plan.anchoredIndices
        )
        // The last two passes can move whole subgraphs, so these are separated again.
        try SubgraphSpacing.enforceTopLevelSubgraphGap(
            graph, nodes: &nodes, theme: theme, config: config
        )
        try SubgraphSpacing.separateSiblingSubgraphs(
            graph, nodes: &nodes, theme: theme, config: config
        )
        if graph.kind == .state {
            try Subgraphs.pushNonMembersOutOfSubgraphs(
                graph, nodes: &nodes, theme: theme, config: config
            )
        }
    }
}
