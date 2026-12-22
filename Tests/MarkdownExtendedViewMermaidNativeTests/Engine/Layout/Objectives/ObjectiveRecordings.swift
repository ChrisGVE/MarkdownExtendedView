// ObjectiveRecordings.swift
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

@testable import MarkdownExtendedViewMermaidNative

/// Reads what the Rust renderer, version 0.2.2 (commit 25e03e8), recorded in
/// `Fixtures/Objectives`.
///
/// - `objectives.json`: positions of nodes before and after each pass of the visual
///   objectives.
/// - `finalized.json`: the parts of a diagram, and the layout made of them.
/// - `label-bounds.json`: layouts before and after the picture was enlarged to hold all
///   labels.
/// - `normalized.json`: graphs before and after missing nodes were added.
/// - `invariants.json`: layouts, most of them broken, and the rules that they break.
///
/// Each file holds one case per line. The cases named `kind/name` come from laying out
/// the flowchart, class, state and entity-relationship sources in `Fixtures/Mermaid`, and
/// those named `generated/…` from laying out short sources in all four directions. The
/// others are generated nodes and edges, which reach more of the code.
///
/// Numbers are written with as many digits as identify a 32-bit value, so that they can be
/// compared exactly. A box is `x, y, width, height`.
enum ObjectiveRecordings {
    static func cases<Case: Decodable>(_ type: Case.Type, _ name: String) throws -> [Case] {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Objectives", isDirectory: true)
        let decoder = JSONDecoder()
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(
            positiveInfinity: "inf", negativeInfinity: "-inf", nan: "NaN"
        )
        let data = try Data(contentsOf: folder.appendingPathComponent("\(name).json"))
        return try decoder.decode([Case].self, from: data)
    }

    static func direction(_ name: String) throws -> Direction {
        try RankingFixtures.value(name, of: RankingFixtures.directions)
    }

    static func kind(_ name: String) throws -> DiagramKind {
        try RankingFixtures.value(name, of: DiagramKind.allCases)
    }

    static func notePosition(_ name: String) throws -> StateNotePosition {
        try RankingFixtures.value(name, of: [.leftOf, .rightOf])
    }

    static func theme(fontSize: Float) -> Theme {
        var theme = Theme.modern
        theme.fontSize = fontSize
        return theme
    }
}

/// Nodes and edges before the visual objectives, and what each pass moved.
struct RecordedObjectives: Decodable {
    struct PlacedNode: Decodable {
        var id: String
        var box: [Float]
        var hidden: Bool?
        var anchor: Bool?
        /// Position in the source; missing when the graph has none for this node.
        var order: Int?
    }

    struct RecordedEdge: Decodable {
        var from: String
        var to: String
        var label: String?
        var startLabel: String?
        var endLabel: String?
        var dotted: Bool?

        var edge: Edge {
            var edge = RankingFixtures.edge(from, to, style: dotted == true ? .dotted : .solid)
            edge.label = label
            edge.startLabel = startLabel
            edge.endLabel = endLabel
            return edge
        }
    }

    struct Group: Decodable {
        var id: String?
        var label: String
        var nodes: [String]
    }

    var name: String
    var kind: String
    var direction: String
    /// Between nodes, then between ranks.
    var spacing: [Float]
    var fontSize: Float
    var maxAspectRatio: Float
    var enabled: Bool
    var graphNodes: Int
    var nodes: [PlacedNode]
    var edges: [RecordedEdge]
    /// The edges given to the passes, where they are not those of the graph.
    var layoutEdges: [RecordedEdge]?
    var subgraphs: [Group]
    /// Whether nodes overlapped before the last pass.
    var overlap: Bool?
    /// The number, x and y of the nodes that each pass moved. Nodes are numbered in the
    /// order of their ids.
    var stages: [[[Float]]]

    func graph() throws -> Graph {
        var graph = Graph()
        graph.kind = try ObjectiveRecordings.kind(kind)
        graph.direction = try ObjectiveRecordings.direction(direction)
        graph.edges = edges.map(\.edge)
        graph.subgraphs = subgraphs.map { Subgraph(id: $0.id, label: $0.label, nodes: $0.nodes) }
        // Only the number of nodes in the graph matters, not what they are.
        for number in 0..<graphNodes {
            graph.nodes["\(number)"] = Node(id: "\(number)", label: "", shape: .rectangle)
        }
        for node in nodes { graph.nodeOrder[node.id] = node.order }
        return graph
    }

    var config: LayoutConfig {
        var config = LayoutConfig()
        config.nodeSpacing = spacing[0]
        config.rankSpacing = spacing[1]
        config.flowchart.objective.maxAspectRatio = maxAspectRatio
        config.flowchart.objective.enabled = enabled
        return config
    }

    var nodeLayouts: SortedMap<String, NodeLayout> {
        var layouts = SortedMap<String, NodeLayout>()
        for node in nodes {
            var layout = NodeLayout.plain(
                id: node.id, LayoutRect(node.box[0], node.box[1], node.box[2], node.box[3]),
                label: .sized(20, 14)
            )
            layout.hidden = node.hidden ?? false
            layout.anchorSubgraph = node.anchor == true ? 0 : nil
            layouts[node.id] = layout
        }
        return layouts
    }
}

/// A layout, or its parts.
struct RecordedGraphLayout: Decodable {
    struct Node: Decodable {
        var id: String
        var box: [Float]
        var label: [Float]
        var hidden: Bool?
    }

    struct RoutedEdge: Decodable {
        var from: String
        var to: String
        /// The points as `x, y, x, y, …`.
        var points: [Float]
        /// Sizes of the centre, start and end label.
        var labels: [[Float]?]
        /// Positions of the centre, start and end label.
        var anchors: [[Float]?]
    }

    struct Area: Decodable {
        var title: String
        var box: [Float]
        var label: [Float]
        var nodes: [String]
        /// Whether the subgraph has neither an outline nor a background.
        var invisible: Bool?
    }

    struct Note: Decodable {
        var box: [Float]
        var label: [Float]
        var lines: [String]
        var position: String
        var target: String
    }

    var kind: String
    var size: [Float]
    var nodes: [Node]
    var edges: [RoutedEdge]
    var subgraphs: [Area]
    var notes: [Note]

    func layout() throws -> Layout {
        var layouts = SortedMap<String, NodeLayout>()
        for node in nodes {
            let box = LayoutRect(node.box[0], node.box[1], node.box[2], node.box[3])
            layouts[node.id] = .plain(id: node.id, box, label: .sized(node.label[0], node.label[1]))
            layouts[node.id]?.hidden = node.hidden ?? false
        }
        return Layout(
            kind: try ObjectiveRecordings.kind(kind), nodes: layouts, edges: edges.map(edge),
            subgraphs: subgraphs.map(subgraph), width: size[0], height: size[1],
            diagram: .graph(stateNotes: try notes.map(note))
        )
    }

    private func edge(_ edge: RoutedEdge) -> EdgeLayout {
        func label(_ size: [Float]?) -> TextBlock? { size.map { .sized($0[0], $0[1]) } }
        func point(_ point: [Float]?) -> LayoutPoint? { point.map { LayoutPoint($0[0], $0[1]) } }
        var layout = EdgeLayout.plain(
            from: edge.from, to: edge.to,
            points: stride(from: 0, to: edge.points.count, by: 2).map {
                LayoutPoint(edge.points[$0], edge.points[$0 + 1])
            },
            label: label(edge.labels[0]), startLabel: label(edge.labels[1]),
            endLabel: label(edge.labels[2])
        )
        layout.labelAnchor = point(edge.anchors[0])
        layout.startLabelAnchor = point(edge.anchors[1])
        layout.endLabelAnchor = point(edge.anchors[2])
        return layout
    }

    private func subgraph(_ area: Area) -> SubgraphLayout {
        var style = NodeStyle()
        if area.invisible == true {
            style.fill = "none"
            style.stroke = "none"
        }
        return SubgraphLayout(
            label: area.title, labelBlock: .sized(area.label[0], area.label[1]),
            nodes: area.nodes, x: area.box[0], y: area.box[1], width: area.box[2],
            height: area.box[3], style: style
        )
    }

    private func note(_ note: Note) throws -> StateNoteLayout {
        StateNoteLayout(
            x: note.box[0], y: note.box[1], width: note.box[2], height: note.box[3],
            label: TextBlock(lines: note.lines, width: note.label[0], height: note.label[1]),
            position: try ObjectiveRecordings.notePosition(note.position), target: note.target
        )
    }
}
