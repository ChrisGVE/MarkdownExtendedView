// SequenceSVGRecording.swift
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

/// A finished layout of a sequence diagram and the document that the Rust renderer,
/// version 0.2.2, made of it, read from `Fixtures/Render/Sequence`.
struct SequenceSVGRecording: Decodable {
    /// Where the diagrams come from.
    enum Source: String, CaseIterable {
        /// The diagrams in `Fixtures/Mermaid/sequence`.
        case fixtures
        /// 100 random diagrams with frames, notes, activations and coloured boxes, some
        /// in the other theme or in another font size.
        case generated
        /// One large diagram, changed by hand after the layout: it has marks and labels
        /// at the ends of messages, styles, links, and routes of all lengths.
        case everything
    }

    let name: String
    let layout: Layout
    let theme: Theme
    /// The document of the Rust renderer, without the names of fonts.
    let svg: String

    private enum Key: CodingKey { case name, theme, fontSize, edgeLabelBackground, layout, svg }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: Key.self)
        name = try values.decode(String.self, forKey: .name)
        svg = try values.decode(String.self, forKey: .svg)
        layout = try values.decode(RecordedSequenceSVG.self, forKey: .layout).layout()
        var theme: Theme = try values.decode(String.self, forKey: .theme) == "modern" ? .modern : .mermaidDefault
        theme.fontSize = try values.decodeIfPresent(Float.self, forKey: .fontSize) ?? theme.fontSize
        theme.edgeLabelBackground = try values.decodeIfPresent(String.self, forKey: .edgeLabelBackground)
            ?? theme.edgeLabelBackground
        self.theme = theme
    }

    static func all(_ source: Source) throws -> [SequenceSVGRecording] {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Render/Sequence/\(source.rawValue).json")
        return try JSONDecoder().decode([SequenceSVGRecording].self, from: Data(contentsOf: file))
    }

    func render() throws -> String {
        try SequenceSVG.render(layout, theme: theme, config: LayoutConfig())
    }
}

// MARK: - Recorded layouts

/// The recorded form of a layout. Numbers are the bit patterns of `Float` values, and
/// what is not set is left out.
private struct RecordedSequenceSVG: Decodable {
    struct Text: Decodable {
        let lines: [String]
        let size: [UInt32]

        var block: TextBlock {
            TextBlock(lines: lines, width: Float(bitPattern: size[0]), height: Float(bitPattern: size[1]))
        }
    }

    struct PlacedLabel: Decodable {
        let at: [UInt32]
        let text: Text

        var label: SequenceLabel {
            SequenceLabel(x: Float(bitPattern: at[0]), y: Float(bitPattern: at[1]), text: text.block)
        }
    }

    struct Link: Decodable { let url: String; let title, target: String? }

    struct Participant: Decodable {
        let id: String
        let frame: [UInt32]
        let label: Text
        let shape: String
        let textColor: String?
        let link: Link?
        let anchorSubgraph: Int?
        let hidden: Bool?
    }

    struct Message: Decodable {
        let from, to: String
        let label, startLabel, endLabel: Text?
        let labelAnchor, startLabelAnchor, endLabelAnchor: [UInt32]?
        let points: [[UInt32]]
        let directed, arrowStart, arrowEnd: Bool?
        let startDecoration, endDecoration: String?
        let style: String
        let stroke, dasharray, labelColor: String?
        let strokeWidth: UInt32?
    }

    /// `ends` holds the `x` of the line and the `y` of both ends.
    struct Line: Decodable { let id: String; let ends: [UInt32] }
    struct Box: Decodable { let frame: [UInt32]; let label: Text?; let color: String? }

    struct Frame: Decodable {
        let kind: String
        let frame, tab: [UInt32]
        let label: PlacedLabel
        let sections: [PlacedLabel]
        let dividers: [UInt32]
    }

    struct Note: Decodable {
        let frame: [UInt32]
        let label: Text
        let position: String
        let participants: [String]
        let index: Int
    }

    struct Activation: Decodable { let frame: [UInt32]; let participant: String; let depth: Int }
    struct Number: Decodable { let at: [UInt32]; let value: Int }

    let size: [UInt32]
    let nodes, footboxes: [Participant]
    let messages: [Message]
    let lifelines: [Line]
    let boxes: [Box]
    let frames: [Frame]
    let notes: [Note]
    let activations: [Activation]
    let numbers: [Number]
}

private extension RecordedSequenceSVG {
    static let shapes: [NodeShape] = [.rectangle, .actorBox, .roundRect, .stadium, .cylinder, .circle]
    static let frameKinds: [SequenceFrameKind] = [.alt, .opt, .loop, .par, .rect, .critical, .break]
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

    static func rect(_ bits: [UInt32]) -> LayoutRect {
        let values = bits.map(Float.init(bitPattern:))
        return LayoutRect(x: values[0], y: values[1], width: values[2], height: values[3])
    }

    func layout() throws -> Layout {
        var nodes = SortedMap<String, NodeLayout>()
        for node in self.nodes { nodes[node.id] = try Self.participant(node) }
        return Layout(
            kind: .sequence, nodes: nodes, edges: try messages.map(Self.message), subgraphs: [],
            width: Float(bitPattern: size[0]), height: Float(bitPattern: size[1]), diagram: .sequence(try data())
        )
    }

    func data() throws -> SequenceData {
        SequenceData(
            lifelines: lifelines.map {
                let ends = $0.ends.map(Float.init(bitPattern:))
                return Lifeline(id: $0.id, x: ends[0], y1: ends[1], y2: ends[2])
            },
            footboxes: try footboxes.map(Self.participant),
            boxes: boxes.map {
                let frame = Self.rect($0.frame)
                return SequenceBoxLayout(
                    x: frame.x, y: frame.y, width: frame.width, height: frame.height,
                    label: $0.label?.block, color: $0.color
                )
            },
            frames: try frames.map(Self.frame),
            notes: try notes.map(Self.note),
            activations: activations.map {
                let frame = Self.rect($0.frame)
                return SequenceActivationLayout(
                    x: frame.x, y: frame.y, width: frame.width, height: frame.height,
                    participant: $0.participant, depth: $0.depth
                )
            },
            numbers: numbers.map {
                let center = Self.point($0.at)
                return SequenceNumberLayout(x: center.x, y: center.y, value: $0.value)
            }
        )
    }

    static func participant(_ node: Participant) throws -> NodeLayout {
        let frame = rect(node.frame)
        return NodeLayout(
            id: node.id, x: frame.x, y: frame.y, width: frame.width, height: frame.height, label: node.label.block,
            shape: try value(node.shape, of: shapes), style: NodeStyle(textColor: node.textColor),
            link: node.link.map { NodeLink(url: $0.url, title: $0.title, target: $0.target) },
            anchorSubgraph: node.anchorSubgraph, hidden: node.hidden ?? false
        )
    }

    static func message(_ message: Message) throws -> EdgeLayout {
        EdgeLayout(
            from: message.from, to: message.to,
            label: message.label?.block, startLabel: message.startLabel?.block, endLabel: message.endLabel?.block,
            labelAnchor: message.labelAnchor.map(point), startLabelAnchor: message.startLabelAnchor.map(point),
            endLabelAnchor: message.endLabelAnchor.map(point), points: message.points.map(point),
            directed: message.directed ?? false, arrowStart: message.arrowStart ?? false,
            arrowEnd: message.arrowEnd ?? false,
            startDecoration: try message.startDecoration.map { try value($0, of: decorations) },
            endDecoration: try message.endDecoration.map { try value($0, of: decorations) },
            style: try value(message.style, of: [.solid, .dotted, .thick]),
            overrideStyle: EdgeStyleOverride(
                stroke: message.stroke, strokeWidth: message.strokeWidth.map(Float.init(bitPattern:)),
                dasharray: message.dasharray, labelColor: message.labelColor
            )
        )
    }

    static func frame(_ frame: Frame) throws -> SequenceFrameLayout {
        let outline = rect(frame.frame)
        return SequenceFrameLayout(
            kind: try value(frame.kind, of: frameKinds), x: outline.x, y: outline.y, width: outline.width,
            height: outline.height, labelBox: rect(frame.tab), label: frame.label.label,
            sectionLabels: frame.sections.map(\.label), dividers: frame.dividers.map(Float.init(bitPattern:))
        )
    }

    static func note(_ note: Note) throws -> SequenceNoteLayout {
        let frame = rect(note.frame)
        return SequenceNoteLayout(
            x: frame.x, y: frame.y, width: frame.width, height: frame.height, label: note.label.block,
            position: try value(note.position, of: [.leftOf, .rightOf, .over]), participants: note.participants,
            index: note.index
        )
    }
}
