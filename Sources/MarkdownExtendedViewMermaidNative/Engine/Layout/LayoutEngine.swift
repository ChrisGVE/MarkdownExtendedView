// LayoutEngine.swift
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

/// Finds the place of everything in a diagram.
enum LayoutEngine {

    /// The finished layout of `graph`.
    ///
    /// `config` holds the settings as the caller chose them. Adjustments to the size
    /// and shape of the diagram are made to a copy, and only while nodes are placed
    /// and edges routed.
    ///
    /// - Throws: `MermaidError.unsupported` for a kind without a layout, and
    ///   `CancellationError` when the task is cancelled.
    static func computeLayout(
        graph: Graph, theme: Theme, config: LayoutConfig
    ) throws -> Layout {
        switch graph.kind {
        case .flowchart, .class, .state, .er:
            return try graphLayout(of: graph, theme: theme, config: config)
        case .sequence:
            return try SequenceLayoutEngine.layout(of: graph, theme: theme, config: config)
        case .pie where config.pie.renderMode == .error:
            return .pieError(for: graph, config: config)
        case .pie:
            return try PieLayoutEngine.computePieLayout(graph, theme: theme, config: config)
        case .gantt:
            return try GanttLayoutEngine.computeGanttLayout(graph, theme: theme, config: config)
        case .mindmap, .journey, .timeline, .requirement, .gitGraph, .c4, .sankey, .quadrant,
             .zenUML, .block, .packet, .kanban, .architecture, .radar, .treemap, .xyChart:
            throw MermaidError.unsupported(graph.kind)
        }
    }

    /// The finished layout of a node-and-edge diagram.
    ///
    /// Only these diagrams take the steps after the first. Charts have no edges to
    /// label and keep their own proportions, and sequence diagrams place their labels
    /// themselves.
    private static func graphLayout(
        of graph: Graph, theme: Theme, config: LayoutConfig
    ) throws -> Layout {
        var layout = try FlowchartLayout.computeFlowchartLayout(
            GraphNormalization.normalizeGraphForLayout(graph), theme: theme, config: config
        )
        PreferredAspectRatio.applyPreferredAspectRatioLayout(&layout, config: config)
        // Labels come last, because they have to avoid everything else.
        try LabelPlacement.resolveAllLabelPositions(in: &layout, theme: theme, config: config)
        GraphLabelBounds.finalizeGraphLabelBounds(&layout)
        return layout
    }
}
