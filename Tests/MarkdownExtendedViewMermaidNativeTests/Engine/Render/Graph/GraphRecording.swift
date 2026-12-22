// GraphRecording.swift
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

/// A finished layout and the document that the Rust renderer, version 0.2.2, made of
/// it, read from `Fixtures/Render/Graph`.
///
/// The recordings named after a diagram kind are the diagrams in `Fixtures/Mermaid`.
/// Those named `everything-` were placed by hand and hold every node shape, every mark
/// at the end of an edge, and labels, styles and links of all sorts.
struct GraphRecording: Decodable {
    let name: String
    let layout: Layout
    let theme: Theme
    /// The document of the Rust renderer.
    let svg: String

    private enum Key: CodingKey { case name, theme, layout, svg }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: Key.self)
        name = try values.decode(String.self, forKey: .name)
        svg = try values.decode(String.self, forKey: .svg)
        layout = try values.decode(RecordedLayout.self, forKey: .layout).layout()
        theme = try values.decode(String.self, forKey: .theme) == "modern" ? .modern : .mermaidDefault
    }

    static func all() throws -> [GraphRecording] {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Render/Graph", isDirectory: true)
        return try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .map { try JSONDecoder().decode(GraphRecording.self, from: Data(contentsOf: $0)) }
    }
}

// MARK: - Recorded layouts

/// The recorded form of a layout. Numbers are the bit patterns of `Float` values, and
/// what is not set is left out.
private struct RecordedLayout: Decodable {
    struct Text: Decodable {
        let lines: [String]
        let size: [UInt32]

        var block: TextBlock {
            TextBlock(lines: lines, width: Float(bitPattern: size[0]), height: Float(bitPattern: size[1]))
        }
    }

    struct Style: Decodable {
        let fill, stroke, textColor, strokeDasharray, lineColor: String?
        let strokeWidth: UInt32?

        var style: NodeStyle {
            NodeStyle(
                fill: fill, stroke: stroke, textColor: textColor, strokeWidth: strokeWidth.map(Float.init(bitPattern:)),
                strokeDasharray: strokeDasharray, lineColor: lineColor
            )
        }
    }

    struct Link: Decodable { let url: String; let title, target: String? }

    struct Node: Decodable {
        let id: String
        let frame: [UInt32]
        let label: Text
        let shape: String
        let style: Style
        let link: Link?
        let anchorSubgraph: Int?
        let hidden: Bool
        let icon: String?
    }

    struct Edge: Decodable {
        let from, to: String
        let label, startLabel, endLabel: Text?
        let labelAnchor, startLabelAnchor, endLabelAnchor: [UInt32]?
        let points: [[UInt32]]
        let directed, arrowStart, arrowEnd: Bool
        let arrowStartKind, arrowEndKind, startDecoration, endDecoration: String?
        let style: String
        let stroke, dasharray, labelColor: String?
        let strokeWidth: UInt32?
    }

    struct Group: Decodable {
        let label: String
        let labelBlock: Text
        let nodes: [String]
        let frame: [UInt32]
        let style: Style
        let icon: String?
    }

    struct Note: Decodable { let frame: [UInt32]; let label: Text; let position, target: String }

    let kind: String
    let size: [UInt32]
    let nodes: [Node]
    let edges: [Edge]
    let subgraphs: [Group]
    let stateNotes: [Note]
}

private extension RecordedLayout {
    static let kinds: [String: DiagramKind] = [
        "flowchart": .flowchart, "class": .class, "state": .state, "er": .er,
    ]
    static let shapes: [NodeShape] = [
        .rectangle, .forkJoin, .roundRect, .stadium, .subroutine, .cylinder, .actorBox, .circle, .doubleCircle,
        .diamond, .hexagon, .parallelogram, .parallelogramAlt, .trapezoid, .trapezoidAlt, .asymmetric,
        .mindmapDefault, .text,
    ]
    static let decorations: [EdgeDecoration] = [
        .circle, .cross, .diamond, .diamondFilled, .crowsFootOne, .crowsFootZeroOne, .crowsFootMany,
        .crowsFootZeroMany,
    ]

    /// The value whose case is called `name`.
    static func value<Value>(_ name: String, of values: [Value]) throws -> Value {
        try XCTUnwrap(values.first { String(describing: $0) == name }, name)
    }

    static func point(_ bits: [UInt32]) -> LayoutPoint {
        LayoutPoint(x: Float(bitPattern: bits[0]), y: Float(bitPattern: bits[1]))
    }

    func layout() throws -> Layout {
        var nodes = SortedMap<String, NodeLayout>()
        for node in self.nodes { nodes[node.id] = try Self.node(node) }
        return Layout(
            kind: try XCTUnwrap(Self.kinds[kind]), nodes: nodes, edges: try edges.map(Self.edge),
            subgraphs: subgraphs.map(Self.group),
            width: Float(bitPattern: size[0]), height: Float(bitPattern: size[1]),
            diagram: .graph(stateNotes: stateNotes.map(Self.note))
        )
    }

    static func node(_ node: Node) throws -> NodeLayout {
        let frame = node.frame.map(Float.init(bitPattern:))
        return NodeLayout(
            id: node.id, x: frame[0], y: frame[1], width: frame[2], height: frame[3], label: node.label.block,
            shape: try value(node.shape, of: shapes), style: node.style.style,
            link: node.link.map { NodeLink(url: $0.url, title: $0.title, target: $0.target) },
            anchorSubgraph: node.anchorSubgraph, hidden: node.hidden, icon: node.icon
        )
    }

    static func edge(_ edge: Edge) throws -> EdgeLayout {
        let heads: [EdgeArrowhead] = [.openTriangle, .classDependency]
        return EdgeLayout(
            from: edge.from, to: edge.to,
            label: edge.label?.block, startLabel: edge.startLabel?.block, endLabel: edge.endLabel?.block,
            labelAnchor: edge.labelAnchor.map(point), startLabelAnchor: edge.startLabelAnchor.map(point),
            endLabelAnchor: edge.endLabelAnchor.map(point),
            points: edge.points.map(point),
            directed: edge.directed, arrowStart: edge.arrowStart, arrowEnd: edge.arrowEnd,
            arrowStartKind: try edge.arrowStartKind.map { try value($0, of: heads) },
            arrowEndKind: try edge.arrowEndKind.map { try value($0, of: heads) },
            startDecoration: try edge.startDecoration.map { try value($0, of: decorations) },
            endDecoration: try edge.endDecoration.map { try value($0, of: decorations) },
            style: try value(edge.style, of: [.solid, .dotted, .thick]),
            overrideStyle: EdgeStyleOverride(
                stroke: edge.stroke, strokeWidth: edge.strokeWidth.map(Float.init(bitPattern:)),
                dasharray: edge.dasharray, labelColor: edge.labelColor
            )
        )
    }

    static func group(_ group: Group) -> SubgraphLayout {
        let frame = group.frame.map(Float.init(bitPattern:))
        return SubgraphLayout(
            label: group.label, labelBlock: group.labelBlock.block, nodes: group.nodes,
            x: frame[0], y: frame[1], width: frame[2], height: frame[3], style: group.style.style, icon: group.icon
        )
    }

    static func note(_ note: Note) -> StateNoteLayout {
        let frame = note.frame.map(Float.init(bitPattern:))
        return StateNoteLayout(
            x: frame[0], y: frame[1], width: frame[2], height: frame[3], label: note.label.block,
            position: note.position == "leftOf" ? .leftOf : .rightOf, target: note.target
        )
    }
}
