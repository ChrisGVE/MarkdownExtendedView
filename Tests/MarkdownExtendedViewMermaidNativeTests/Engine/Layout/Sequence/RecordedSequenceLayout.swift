// RecordedSequenceLayout.swift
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

import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// Every field of a recorded sequence layout.
struct RecordedSequenceLayout: Decodable {
    typealias Text = RecordedWholeLayout.Text

    struct Lifeline: Decodable {
        var id: String
        var x: Float
        var y: [Float]
    }

    /// Everything but the y is the same as in the box of the participant at the top.
    struct Footbox: Decodable {
        var id: String
        var y: Float
    }

    struct Box: Decodable {
        var frame: [Float]
        var label: Text?
        var color: String?
    }

    struct Label: Decodable {
        var at: [Float]
        var text: Text
    }

    struct Frame: Decodable {
        var kind: String
        var frame: [Float]
        var tab: [Float]
        var label: Label
        var sections: [Label]
        var dividers: [Float]
    }

    struct Note: Decodable {
        var frame: [Float]
        var label: Text
        var position: String
        var participants: [String]
        var index: Int
    }

    struct Activation: Decodable {
        var frame: [Float]
        var participant: String
        var depth: Int
    }

    struct Number: Decodable {
        var at: [Float]
        var value: Int
    }

    struct Sequence: Decodable {
        var lifelines: [Lifeline]
        var footboxes: [Footbox]
        var boxes: [Box]?
        var frames: [Frame]?
        var notes: [Note]?
        var activations: [Activation]?
        var numbers: [Number]?
    }

    /// The parts that every kind of diagram has.
    private var common: RecordedWholeLayout
    var sequence: Sequence

    private enum CodingKeys: CodingKey {
        case sequence
    }

    init(from decoder: any Decoder) throws {
        common = try RecordedWholeLayout(from: decoder)
        sequence = try decoder.container(keyedBy: CodingKeys.self)
            .decode(Sequence.self, forKey: .sequence)
    }

    func layout() throws -> Layout {
        var layout = try common.layout()
        layout.diagram = .sequence(try sequence.data(nodes: layout.nodes))
        return layout
    }
}

// MARK: - Conversion

private extension RecordedWholeLayout.Text {
    var block: TextBlock { TextBlock(lines: lines, width: size[0], height: size[1]) }
}

private extension RecordedSequenceLayout.Label {
    var label: SequenceLabel { SequenceLabel(x: at[0], y: at[1], text: text.block) }
}

private extension RecordedSequenceLayout.Sequence {
    func data(nodes: SortedMap<String, NodeLayout>) throws -> SequenceData {
        SequenceData(
            lifelines: lifelines.map { Lifeline(id: $0.id, x: $0.x, y1: $0.y[0], y2: $0.y[1]) },
            footboxes: try footboxes.map {
                var box = try XCTUnwrap(nodes[$0.id], $0.id)
                box.y = $0.y
                return box
            },
            boxes: (boxes ?? []).map {
                SequenceBoxLayout(
                    x: $0.frame[0], y: $0.frame[1], width: $0.frame[2], height: $0.frame[3],
                    label: $0.label?.block, color: $0.color
                )
            },
            frames: try (frames ?? []).map { try $0.frameLayout() },
            notes: try (notes ?? []).map { try $0.noteLayout() },
            activations: (activations ?? []).map {
                SequenceActivationLayout(
                    x: $0.frame[0], y: $0.frame[1], width: $0.frame[2], height: $0.frame[3],
                    participant: $0.participant, depth: $0.depth
                )
            },
            numbers: (numbers ?? []).map {
                SequenceNumberLayout(x: $0.at[0], y: $0.at[1], value: $0.value)
            }
        )
    }
}

private extension RecordedSequenceLayout.Frame {
    func frameLayout() throws -> SequenceFrameLayout {
        SequenceFrameLayout(
            kind: try SequenceFrameKind(recorded: kind),
            x: frame[0], y: frame[1], width: frame[2], height: frame[3],
            labelBox: RoutingRecordings.rect(tab), label: label.label,
            sectionLabels: sections.map(\.label), dividers: dividers
        )
    }
}

private extension RecordedSequenceLayout.Note {
    func noteLayout() throws -> SequenceNoteLayout {
        SequenceNoteLayout(
            x: frame[0], y: frame[1], width: frame[2], height: frame[3], label: label.block,
            position: try SequenceNotePosition(recorded: position), participants: participants,
            index: index
        )
    }
}
