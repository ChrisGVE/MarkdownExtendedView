// PostRoute.swift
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

/// The steps after the edges are routed.
enum PostRoute {
    /// Tidy the paths of all edges together. How much is done depends on the kind of
    /// diagram.
    static func applyEdgePathCleanup(
        graph: Graph, nodes: SortedMap<String, NodeLayout>, routedPoints: inout [[LayoutPoint]],
        config: LayoutConfig
    ) throws {
        switch graph.kind {
        case .flowchart, .class, .er, .state:
            try PathCleanup.reduceOrthogonalPathCrossings(
                graph: graph, nodes: nodes, routedPoints: &routedPoints, config: config
            )
        default:
            return
        }
        if graph.kind == .flowchart || graph.kind == .er {
            try PathCleanup.deoverlapFlowchartPaths(
                graph: graph, nodes: nodes, routedPoints: &routedPoints, config: config
            )
        }
        guard graph.kind == .flowchart else { return }
        try PathCleanup.simplifyFlowchartDetourRectangles(
            graph: graph, nodes: nodes, routedPoints: &routedPoints
        )
        PathCleanup.simplifyFlowchartAxisOscillations(&routedPoints)
        try PathCleanup.detourFlowchartPathsAroundNonEndpointNodes(
            graph: graph, nodes: nodes, routedPoints: &routedPoints, config: config
        )
        PathCleanup.simplifyFlowchartAxisOscillations(&routedPoints)
    }

    /// The edges of the layout.
    ///
    /// - Parameters:
    ///   - routedPoints: The path of each edge, by index into `Graph.edges`.
    ///   - labelAnchors: The centre of each label, as far as it is known.
    static func buildEdgeLayouts(
        _ input: EdgePipeline.Input, routedPoints: [[LayoutPoint]], labelAnchors: [LayoutPoint?]
    ) -> [EdgeLayout] {
        input.graph.edges.enumerated().map { index, edge in
            EdgeLayout(
                from: edge.from, to: edge.to,
                label: input.labels.label(at: index),
                startLabel: input.startLabels.label(at: index),
                endLabel: input.endLabels.label(at: index),
                labelAnchor: labelAnchors[index], startLabelAnchor: nil, endLabelAnchor: nil,
                points: routedPoints[index],
                directed: edge.directed, arrowStart: edge.arrowStart, arrowEnd: edge.arrowEnd,
                arrowStartKind: edge.arrowStartKind, arrowEndKind: edge.arrowEndKind,
                startDecoration: edge.startDecoration, endDecoration: edge.endDecoration,
                style: edge.style, overrideStyle: NodeStyles.resolveEdgeStyle(index, graph: input.graph)
            )
        }
    }
}
