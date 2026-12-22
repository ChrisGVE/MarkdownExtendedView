// RenderFixtures.swift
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

@testable import MarkdownExtendedViewMermaidNative

/// The inputs from which the values in `Fixtures/Render/helpers.txt` were made.
enum RenderFixtures {
    static let theme = Theme(
        fontFamily: "Inter, \"Segoe UI\", 'DejaVu Sans' , ,sans-serif",
        fontSize: 14, primaryColor: "#F8FAFC", primaryTextColor: "#0F172A",
        primaryBorderColor: "#94A3B8", lineColor: "#64748B", secondaryColor: "#E2E8F0",
        tertiaryColor: "#FFFFFF", edgeLabelBackground: "#FFFFFF", clusterBackground: "#F1F5F9",
        clusterBorder: "#CBD5E1", background: "#FFFFFF", sequenceActorFill: "#F8FAFC",
        sequenceActorBorder: "#94A3B8", sequenceActorLine: "#64748B", sequenceNoteFill: "#FFF7ED",
        sequenceNoteBorder: "#FDBA74", sequenceActivationFill: "#E2E8F0",
        sequenceActivationBorder: "#94A3B8", textColor: "#112233",
        gitColors: [], gitInvColors: [], gitBranchLabelColors: [],
        gitCommitLabelColor: "#000", gitCommitLabelBackground: "#fff", gitTagLabelColor: "#000",
        gitTagLabelBackground: "#fff", gitTagLabelBorder: "#000", pieColors: [],
        pieTitleTextSize: 25, pieTitleTextColor: "#000", pieSectionTextSize: 17,
        pieSectionTextColor: "#000", pieLegendTextSize: 17, pieLegendTextColor: "#000",
        pieStrokeColor: "#000", pieStrokeWidth: 2, pieOuterStrokeWidth: 2,
        pieOuterStrokeColor: "#000", pieOpacity: 0.7
    )

    static let config = LayoutConfig()

    static let writer = SVGTextWriter(theme: theme, config: config)

    static func label(_ lines: String...) -> TextBlock {
        TextBlock(lines: lines, width: 40, height: 20)
    }

    static func node(_ lines: String...) -> NodeLayout {
        NodeLayout(
            id: "A", x: 10.25, y: 20.5, width: 120.4, height: 88.8,
            label: TextBlock(lines: lines, width: 40, height: 20),
            shape: .rectangle, style: NodeStyle(), hidden: false
        )
    }

    static func edge(stroke: String?) -> EdgeLayout {
        EdgeLayout(
            from: "a", to: "b", points: [], directed: true, arrowStart: false, arrowEnd: false,
            style: .solid, overrideStyle: EdgeStyleOverride(stroke: stroke)
        )
    }

    /// A layout with edges in three colours, one of them that of the theme.
    static func layout(
        _ kind: DiagramKind,
        _ diagram: DiagramData = .graph(stateNotes: []),
        width: Float,
        height: Float
    ) -> Layout {
        let strokes: [String?] = ["red", nil, "#64748B", "hsl(120deg 100% 50% / 0.5)", "red"]
        return Layout(
            kind: kind, nodes: SortedMap(), edges: strokes.map(edge(stroke:)), subgraphs: [],
            width: width, height: height, diagram: diagram
        )
    }

    static func sequence(footboxes: [NodeLayout] = []) -> DiagramData {
        .sequence(SequenceData(
            lifelines: [], footboxes: footboxes, boxes: [], frames: [], notes: [], activations: [], numbers: []
        ))
    }

    static let pie = DiagramData.pie(
        PieData(slices: [], legend: [], center: LayoutPoint(x: 0, y: 0), radius: 0)
    )

    static func gitGraph(offsetX: Float, offsetY: Float) -> DiagramData {
        .gitGraph(GitGraphLayout(
            branches: [], commits: [], arrows: [], width: 300.55, height: 120,
            offsetX: offsetX, offsetY: offsetY, maxPos: 0, direction: .leftRight
        ))
    }
}
