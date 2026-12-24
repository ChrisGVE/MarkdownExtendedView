// Policy.swift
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

/// Adapts the layout settings to the size and shape of a graph.
enum FlowchartPolicy {

    /// The settings to lay `graph` out with, before its nodes are measured.
    ///
    /// Entity-relationship diagrams are packed closer. A flowchart is packed closer
    /// the more nodes it has, and small or star-shaped ones do without the grid
    /// router.
    static func applyInitialConfigHeuristics(
        _ graph: Graph, config: LayoutConfig
    ) -> LayoutConfig {
        var config = config
        switch graph.kind {
        case .er:
            config.nodeSpacing *= 0.80
            config.rankSpacing *= 0.80
            // Relations cross each other a lot; more sweeps remove more crossings.
            config.flowchart.orderPasses = max(config.flowchart.orderPasses, 10)
        case .flowchart:
            let profile = DensityProfile(graph)
            if let scale = spacingScale(for: profile, auto: config.flowchart.autoSpacing) {
                let least = config.flowchart.autoSpacing.minSpacing
                config.nodeSpacing = Float.maximum(config.nodeSpacing * scale, least)
                config.rankSpacing = Float.maximum(config.rankSpacing * scale, least)
            }
            if profile.nodeCount >= 12, profile.hubRatio >= 0.40, profile.density <= 2.5 {
                config.flowchart.routing.enableGridRouter = false
                config.flowchart.routing.snapPortsToGrid = false
            }
            if isTinyGraphLayout(graph) {
                config.flowchart.orderPasses = 1
                config.flowchart.routing.enableGridRouter = false
                config.flowchart.routing.snapPortsToGrid = false
            }
        default:
            break
        }
        return config
    }

    /// Tighten or widen the spacing to suit the measured `nodes`.
    ///
    /// In a cancelled task the spacing is of no use, and the caller has to give up.
    static func applyMeasuredSpacingHeuristics(
        _ graph: Graph, theme: Theme, config: inout LayoutConfig,
        nodes: SortedMap<String, NodeLayout>
    ) {
        let auto = config.flowchart.autoSpacing
        if auto.enabled {
            config.nodeSpacing = adaptiveSpacing(
                for: nodes, min: auto.minSpacing, max: config.nodeSpacing
            )
            config.rankSpacing = adaptiveSpacing(
                for: nodes, min: auto.minSpacing, max: config.rankSpacing
            )
        }
        guard graph.kind == .flowchart else { return }

        let profile = DensityProfile(graph)
        if auto.enabled, profile.nodeCount >= 10, profile.hubRatio >= 0.30, profile.density <= 3 {
            let scale = clamp(0.92 - (profile.hubRatio - 0.30) * 0.55, 0.62, 0.92)
            let least = Float.maximum(auto.minSpacing * 0.5, 14)
            config.nodeSpacing = Float.maximum(config.nodeSpacing * scale, least)
            config.rankSpacing = Float.maximum(config.rankSpacing * scale, least)
        }
        if let least = labelSpacingFloor(graph, theme: theme, config: config) {
            config.nodeSpacing = Float.maximum(config.nodeSpacing, least)
            config.rankSpacing = Float.maximum(config.rankSpacing, least)
        }
    }

    /// Whether a graph is small enough for the simplest layout: at most four nodes
    /// and four edges, no subgraph and no directed cycle.
    static func isTinyGraphLayout(_ graph: Graph) -> Bool {
        graph.subgraphs.isEmpty && graph.nodes.count <= 4 && graph.edges.count <= 4
            && !hasDirectedCycle(graph)
    }
}
