// VisualObjectives.swift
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

/// Improves the positions of nodes that are ranked and ordered already, before the
/// edges are routed.
///
/// Four passes run one after the other: they close wide gaps in large flowcharts, make
/// room for edge labels, wrap a long line of subgraphs into rows, and move overlapping
/// nodes apart. "Main" is the axis on which ranks advance and "cross" the other one.
enum VisualObjectives {

    /// Run all passes on `nodes`.
    ///
    /// - Parameters:
    ///   - layoutEdges: The edges of `graph`, with an end that names a subgraph replaced
    ///     by the node that stands for it.
    ///   - config: The settings after spacing was adapted to the size of the graph.
    static func applyVisualObjectives(
        graph: Graph, layoutEdges: [Edge], nodes: inout SortedMap<String, NodeLayout>,
        theme: Theme, config: LayoutConfig
    ) throws {
        guard config.flowchart.objective.enabled else { return }
        var boxes = NodeBoxes(nodes)
        try compactLargeFlowchartWhitespace(graph: graph, nodes: &boxes, config: config)
        try relaxEdgeSpanConstraints(
            graph: graph, layoutEdges: layoutEdges, nodes: &boxes, theme: theme, config: config
        )
        try rebalanceTopLevelSubgraphsAspect(graph: graph, nodes: &boxes, config: config)
        if try needsOverlapPass(kind: graph.kind, nodes: boxes) {
            try resolveNodeOverlaps(graph: graph, nodes: &boxes, config: config)
        }
        boxes.move(&nodes)
    }

    /// Whether nodes of a diagram of this kind may have to be moved apart.
    static func needsOverlapPass(kind: DiagramKind, nodes: NodeBoxes) throws -> Bool {
        switch kind {
        case .class: return true
        case .flowchart, .state, .er: return try hasVisibleNodeOverlap(nodes)
        default: return false
        }
    }
}

/// The smallest range that holds every span added to it.
struct SpanUnion {
    private(set) var min = Float.greatestFiniteMagnitude
    private(set) var max = -Float.greatestFiniteMagnitude

    mutating func add(_ span: (start: Float, end: Float)) {
        min = Float.minimum(min, span.start)
        max = Float.maximum(max, span.end)
    }

    mutating func shift(by delta: Float) {
        min += delta
        max += delta
    }

    /// Whether nothing was added.
    var isEmpty: Bool { min == Float.greatestFiniteMagnitude }

    /// Length of the range, at least 1.
    var length: Float { Float.maximum(max - min, 1) }
}
