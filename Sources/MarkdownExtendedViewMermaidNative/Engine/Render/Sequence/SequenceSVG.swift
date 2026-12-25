// SequenceSVG.swift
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

/// Writes sequence diagrams as SVG.
///
/// The drawing is that of the Rust renderer, made of plain shapes and single lines of
/// text, which are what the view that shows the diagrams can draw.
enum SequenceSVG {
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
        guard layout.kind == .sequence, case let .sequence(data) = layout.diagram else {
            throw MermaidError.unsupported(layout.kind)
        }
        let writer = SequenceSVGWriter(theme: theme, config: config)
        var markup = SVGMarkup()
        func draw<Element>(_ elements: [Element], _ write: (Element) -> SVGMarkup) throws {
            for element in elements {
                try Task.checkCancellation()
                markup.append(write(element))
            }
        }
        try draw(data.boxes, writer.box)
        try draw(data.frames, writer.frame)
        try draw(data.lifelines, writer.lifeline)
        try draw(data.activations, writer.activation)
        try draw(data.notes, writer.note)
        for (index, message) in layout.edges.enumerated() {
            try Task.checkCancellation()
            markup.append(writer.message(message, index: index))
        }
        try draw(data.numbers, writer.number)
        for (_, node) in layout.nodes where !node.hidden && node.anchorSubgraph == nil {
            try Task.checkCancellation()
            markup.append(writer.participant(node))
        }
        try draw(data.footboxes, writer.participant)
        // The last element is incomplete when the task was cancelled during it.
        try Task.checkCancellation()
        return markup
    }
}

/// Writes the elements of one sequence diagram.
///
/// An element with many parts ends early when the task is cancelled. Whoever puts the
/// elements together has to check for that at the end.
struct SequenceSVGWriter {
    let theme: Theme
    let text: SVGTextWriter
    /// Writes the elements that sequence diagrams share with graphs.
    let graph: GraphSVGWriter

    init(theme: Theme, config: LayoutConfig) {
        self.theme = theme
        text = SVGTextWriter(theme: theme, config: config)
        graph = GraphSVGWriter(kind: .sequence, theme: theme, config: config)
    }
}
