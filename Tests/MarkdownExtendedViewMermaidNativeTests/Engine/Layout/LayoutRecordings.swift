// LayoutRecordings.swift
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
import Foundation
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// Reads the complete layouts that the Rust renderer, version 0.2.2 (commit 25e03e8),
/// made of a source. They are the results of its function `compute_layout`.
///
/// - `diagrams.json`: the flowchart, class, state and entity-relationship sources in
///   `Fixtures/Mermaid`, with the default settings and the modern theme.
/// - `sources.json`: more sources, some with other settings. Each holds its own text.
///
/// Numbers are written with as many digits as identify a 32-bit value, so that they can
/// be compared exactly. What has its usual value is left out: a frame is
/// `x, y, width, height`, a path `x, y, x, y, …`, the shape of a node a rectangle and the
/// line of an edge solid.
enum LayoutRecordings {
    static func load(_ name: String) throws -> [RecordedLayoutCase] {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Layouts", isDirectory: true)
        return try load(from: folder.appendingPathComponent("\(name).json"))
    }

    static func load(from file: URL) throws -> [RecordedLayoutCase] {
        try JSONDecoder().decode([RecordedLayoutCase].self, from: Data(contentsOf: file))
    }
}

/// A source with its settings, and the layout made of it.
struct RecordedLayoutCase: Decodable {
    struct Group: Decodable {
        var id: String?
        var label: String
        var nodes: [String]
    }

    var name: String
    /// Missing for the sources in `Fixtures/Mermaid`.
    var source: String?
    var nodeSpacing: Float?
    var rankSpacing: Float?
    var aspectRatio: Float?
    var fontSize: Float?
    /// `mermaidDefault`, or nothing for the modern theme.
    var theme: String?
    /// Groups of classes. The parser makes none, but the layout can place them.
    var subgraphs: [Group]?
    var layout: RecordedWholeLayout?

    var renderTheme: Theme {
        var theme: Theme = theme == "mermaidDefault" ? .mermaidDefault : .modern
        if let fontSize { theme.fontSize = fontSize }
        return theme
    }

    var config: LayoutConfig {
        var config = LayoutConfig()
        if let nodeSpacing { config.nodeSpacing = nodeSpacing }
        if let rankSpacing { config.rankSpacing = rankSpacing }
        config.preferredAspectRatio = aspectRatio
        return config
    }

    /// The layout that the engine makes of `source`, or of the source of the case.
    func computedLayout(of source: String? = nil) throws -> Layout {
        var graph = try MermaidParser.parse(XCTUnwrap(source ?? self.source, name)).graph
        graph.subgraphs += (subgraphs ?? []).map {
            Subgraph(id: $0.id, label: $0.label, nodes: $0.nodes)
        }
        return try LayoutEngine.computeLayout(graph: graph, theme: renderTheme, config: config)
    }
}

/// Every field of a layout.
struct RecordedWholeLayout: Decodable {
    struct Text: Decodable {
        var lines: [String]
        var size: [Float]
    }

    struct Style: Decodable {
        var fill, stroke, textColor, strokeDasharray, lineColor: String?
        var strokeWidth: Float?
    }

    struct Link: Decodable {
        var url: String
        var title, target: String?
    }

    struct Node: Decodable {
        var id: String
        var frame: [Float]
        var label: Text
        var shape: String?
        var style: Style?
        var link: Link?
        var anchorSubgraph: Int?
        var hidden: Bool?
        var icon: String?
    }

    struct LineStyle: Decodable {
        var stroke, dasharray, labelColor: String?
        var strokeWidth: Float?
    }

    struct Edge: Decodable {
        var from, to: String
        var label, startLabel, endLabel: Text?
        var labelAnchor, startLabelAnchor, endLabelAnchor: [Float]?
        var path: [Float]
        var directed, arrowStart, arrowEnd: Bool?
        var arrowStartKind, arrowEndKind, startDecoration, endDecoration: String?
        var line: String?
        var override: LineStyle?
    }

    struct Group: Decodable {
        var title: String
        var label: Text
        var nodes: [String]
        var frame: [Float]
        var style: Style?
        var icon: String?
    }

    struct Note: Decodable {
        var frame: [Float]
        var label: Text
        var position, target: String
    }

    var kind: String
    var size: [Float]
    var nodes: [Node]
    var edges: [Edge]?
    var subgraphs: [Group]?
    var notes: [Note]?
}

// MARK: - Conversion

extension RecordedWholeLayout {
    func layout() throws -> Layout {
        var layouts = SortedMap<String, NodeLayout>()
        for node in nodes { layouts[node.id] = try node.layout() }
        return Layout(
            kind: try RankingFixtures.value(kind, of: DiagramKind.allCases), nodes: layouts,
            edges: try (edges ?? []).map { try $0.layout() },
            subgraphs: (subgraphs ?? []).map(\.layout), width: size[0], height: size[1],
            diagram: .graph(stateNotes: try (notes ?? []).map { try $0.layout() })
        )
    }
}

private extension RecordedWholeLayout.Text {
    var block: TextBlock { TextBlock(lines: lines, width: size[0], height: size[1]) }
}

private extension Optional where Wrapped == RecordedWholeLayout.Style {
    var value: NodeStyle {
        NodeStyle(
            fill: self?.fill, stroke: self?.stroke, textColor: self?.textColor,
            strokeWidth: self?.strokeWidth, strokeDasharray: self?.strokeDasharray,
            lineColor: self?.lineColor
        )
    }
}

private extension RecordedWholeLayout.Node {
    func layout() throws -> NodeLayout {
        NodeLayout(
            id: id, x: frame[0], y: frame[1], width: frame[2], height: frame[3], label: label.block,
            shape: try shape.map(RoutingRecordings.shape(named:)) ?? .rectangle, style: style.value,
            link: link.map { NodeLink(url: $0.url, title: $0.title, target: $0.target) },
            anchorSubgraph: anchorSubgraph, hidden: hidden ?? false, icon: icon
        )
    }
}

private extension RecordedWholeLayout.Edge {
    func layout() throws -> EdgeLayout {
        func point(_ numbers: [Float]?) -> LayoutPoint? {
            numbers.map { LayoutPoint(x: $0[0], y: $0[1]) }
        }
        let heads: [EdgeArrowhead] = [.openTriangle, .classDependency]
        let decorations: [EdgeDecoration] = [
            .circle, .cross, .diamond, .diamondFilled, .crowsFootOne, .crowsFootZeroOne,
            .crowsFootMany, .crowsFootZeroMany,
        ]
        return EdgeLayout(
            from: from, to: to, label: label?.block, startLabel: startLabel?.block,
            endLabel: endLabel?.block, labelAnchor: point(labelAnchor),
            startLabelAnchor: point(startLabelAnchor), endLabelAnchor: point(endLabelAnchor),
            points: stride(from: 0, to: path.count, by: 2).map { LayoutPoint(x: path[$0], y: path[$0 + 1]) },
            directed: directed ?? false, arrowStart: arrowStart ?? false, arrowEnd: arrowEnd ?? false,
            arrowStartKind: try arrowStartKind.map { try RankingFixtures.value($0, of: heads) },
            arrowEndKind: try arrowEndKind.map { try RankingFixtures.value($0, of: heads) },
            startDecoration: try startDecoration.map { try RankingFixtures.value($0, of: decorations) },
            endDecoration: try endDecoration.map { try RankingFixtures.value($0, of: decorations) },
            style: try line.map { try RankingFixtures.value($0, of: [.dotted, .thick]) } ?? .solid,
            overrideStyle: EdgeStyleOverride(
                stroke: override?.stroke, strokeWidth: override?.strokeWidth,
                dasharray: override?.dasharray, labelColor: override?.labelColor
            )
        )
    }
}

private extension RecordedWholeLayout.Group {
    var layout: SubgraphLayout {
        SubgraphLayout(
            label: title, labelBlock: label.block, nodes: nodes, x: frame[0], y: frame[1],
            width: frame[2], height: frame[3], style: style.value, icon: icon
        )
    }
}

private extension RecordedWholeLayout.Note {
    func layout() throws -> StateNoteLayout {
        StateNoteLayout(
            x: frame[0], y: frame[1], width: frame[2], height: frame[3], label: label.block,
            position: try RankingFixtures.value(position, of: [.leftOf, .rightOf]), target: target
        )
    }
}
