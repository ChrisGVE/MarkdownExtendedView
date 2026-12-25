// MermaidEngine.swift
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

/// The path from the source of a diagram to its picture.
enum MermaidEngine {

    /// The SVG document that shows `source`.
    ///
    /// Equal arguments give equal text.
    ///
    /// - Parameters:
    ///   - config: The theme and the settings the diagram starts from. Its own
    ///     `%%{init}%%` directive changes them.
    ///   - maxNodes: Most nodes the diagram may have, or `nil` for the bound in `Limits`.
    ///   - font: Gives the widths of texts. It has to be usable, although they could be
    ///     estimated without it: the picture would be a different one.
    /// - Throws: `MermaidError` when there is no picture, and `CancellationError` when
    ///   the task is cancelled.
    static func renderSVG(
        _ source: String, config: MermaidConfig, maxNodes: Int? = nil,
        font: TextMeasurer = .shared
    ) throws -> String {
        let diagram = try MermaidParser.parse(source)
        let write = try writer(for: diagram.graph.kind)
        // Placing the nodes is what takes time, so their number is checked before.
        guard WorkUnits.count(in: diagram.graph) <= maxNodes ?? WorkUnits.limit(for: diagram.graph.kind)
        else { throw MermaidError.tooLarge }

        let config = effectiveConfig(config, settings: diagram.settings)
        try font.prepare()
        let layout = try LayoutEngine.computeLayout(
            graph: diagram.graph, theme: config.theme, config: config.layout
        )
        return try write(layout, config.theme, config.layout)
    }

    /// Writes the document that shows a finished layout.
    private typealias Writer = (Layout, Theme, LayoutConfig) throws -> String

    /// - Throws: `MermaidError.unsupported` for a kind that cannot be drawn.
    private static func writer(for kind: DiagramKind) throws -> Writer {
        switch kind {
        case .flowchart, .class, .state, .er:
            return { try GraphSVG.render($0, theme: $1, config: $2) }
        case .sequence:
            return { try SequenceSVG.render($0, theme: $1, config: $2) }
        case .pie:
            return PieSVG.render
        case .gantt:
            return GanttSVG.render
        case .mindmap, .journey, .timeline, .requirement, .gitGraph, .c4, .sankey, .quadrant,
             .zenUML, .block, .packet, .kanban, .architecture, .radar, .treemap, .xyChart:
            throw MermaidError.unsupported(kind)
        }
    }

    /// The settings of a render: those of the caller, changed by the directive of the
    /// diagram, within the bounds that keep the layout short.
    ///
    /// Where both set the same value, the directive wins.
    private static func effectiveConfig(
        _ config: MermaidConfig, settings: JSONValue?
    ) -> MermaidConfig {
        var config = config
        if let settings { InitDirectiveSettings.apply(settings, to: &config) }
        config.clampToLimits()
        return config
    }
}
