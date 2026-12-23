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
        var layout: Layout
        switch graph.kind {
        case .flowchart, .class, .state, .er:
            layout = try FlowchartLayout.computeFlowchartLayout(
                GraphNormalization.normalizeGraphForLayout(graph), theme: theme, config: config
            )
        case .sequence, .pie, .mindmap, .journey, .timeline, .gantt, .requirement, .gitGraph,
             .c4, .sankey, .quadrant, .zenUML, .block, .packet, .kanban, .architecture, .radar,
             .treemap, .xyChart:
            throw MermaidError.unsupported(graph.kind)
        }
        PreferredAspectRatio.applyPreferredAspectRatioLayout(&layout, config: config)
        // Labels come last, because they have to avoid everything else.
        try LabelPlacement.resolveAllLabelPositions(in: &layout, theme: theme, config: config)
        GraphLabelBounds.finalizeGraphLabelBounds(&layout)
        return layout
    }
}
