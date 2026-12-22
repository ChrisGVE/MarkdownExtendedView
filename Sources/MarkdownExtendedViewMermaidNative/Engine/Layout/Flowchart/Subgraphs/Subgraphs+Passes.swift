// Subgraphs+Passes.swift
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

    /// Run the passes that place the members of subgraphs, in their order.
    ///
    /// - Parameters:
    ///   - anchoredIndices: the subgraphs of `anchorInfo`, by index.
    ///   - anchorInfo: what `applySubgraphAnchorSizes` returned.
    static func applySubgraphNodeLayoutPasses(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig,
        anchoredIndices: Set<Int>, anchorInfo: [String: SubgraphAnchorInfo]
    ) throws {
        if graph.subgraphs.isEmpty { return }
        if graph.kind != .state {
            try applySubgraphDirectionOverrides(
                graph, nodes: &nodes, config: config, skipping: anchoredIndices
            )
        }
        if !anchorInfo.isEmpty {
            try alignSubgraphsToAnchorNodes(
                graph, anchorInfo: anchorInfo, nodes: &nodes, config: config
            )
            if graph.kind == .state {
                try applyStateSubgraphLayouts(
                    graph, nodes: &nodes, config: config, skipping: anchoredIndices
                )
            }
        }
        try applyOrthogonalRegionBands(graph, nodes: &nodes, config: config)

        // The groups of a flowchart are spaced by `SubgraphSpacing` instead.
        if graph.kind != .state, graph.kind != .flowchart {
            try applySubgraphBands(graph, nodes: &nodes, config: config)
        }
    }
}
