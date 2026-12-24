// GraphSVG.swift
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

/// Writes flowcharts and class, state and entity-relationship diagrams as SVG.
///
/// The drawing is that of the Rust renderer, made of plain shapes and single lines of
/// text, which are what the view that shows the diagrams can draw.
enum GraphSVG {
    /// The complete document for a finished layout.
    ///
    /// Throws `MermaidError.unsupported` for a layout of any other kind,
    /// `MermaidError.internalFailure` when a number in the layout is not finite, and
    /// `CancellationError` when the task is cancelled.
    static func render(
        _ layout: Layout,
        theme: Theme,
        config: LayoutConfig,
        dimensions: SVGCanvas.Size? = nil
    ) throws -> String {
        try SVGDocument.render(
            layout, theme: theme, config: config, dimensions: dimensions,
            drawing: drawing(of: layout, theme: theme, config: config)
        )
    }

    /// The elements of the diagram, from the back to the front.
    private static func drawing(of layout: Layout, theme: Theme, config: LayoutConfig) throws -> SVGMarkup {
        let kinds: [DiagramKind] = [.flowchart, .class, .state, .er]
        guard kinds.contains(layout.kind), case let .graph(stateNotes) = layout.diagram else {
            throw MermaidError.unsupported(layout.kind)
        }
        let writer = GraphSVGWriter(kind: layout.kind, theme: theme, config: config)
        var markup = SVGMarkup()
        for subgraph in layout.subgraphs {
            try Task.checkCancellation()
            markup.append(writer.subgraph(subgraph))
        }
        for note in stateNotes {
            try Task.checkCancellation()
            markup.append(writer.stateNote(note))
        }
        for (index, edge) in layout.edges.enumerated() {
            try Task.checkCancellation()
            markup.append(writer.edge(edge, index: index, nodes: layout.nodes))
        }
        for (_, node) in layout.nodes {
            try Task.checkCancellation()
            markup.append(writer.node(node))
        }
        // The last element is incomplete when the task was cancelled during it.
        try Task.checkCancellation()
        return markup
    }
}

/// Writes the elements of one diagram.
///
/// An element with many lines ends early when the task is cancelled. Whoever puts the
/// elements together has to check for that at the end.
struct GraphSVGWriter {
    let kind: DiagramKind
    let theme: Theme
    let config: LayoutConfig
    let text: SVGTextWriter
    /// The size of labels. State diagrams have smaller ones, except in a state with
    /// members.
    let labelFontSize: Float

    init(kind: DiagramKind, theme: Theme, config: LayoutConfig) {
        self.kind = kind
        self.theme = theme
        self.config = config
        text = SVGTextWriter(theme: theme, config: config)
        labelFontSize = kind == .state ? theme.fontSize * 0.85 : theme.fontSize
    }
}
