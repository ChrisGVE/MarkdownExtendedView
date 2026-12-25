// SequenceRecordings.swift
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

/// Reads `Fixtures/Sequence/layouts.json`: sequence diagrams with the complete layouts that
/// the Rust renderer, version 0.2.2 (commit 25e03e8), made of them.
///
/// The names that start with `sequence/` are the diagrams of its test suite. The others are
/// generated, with every kind of frame, note and arrow, and in part with things that the
/// layout handles but no source makes: styles, links, labels at the ends of messages, and
/// participants without a node.
///
/// `graph` is what the Rust parser read in `source`, with those changes. `layout` is the
/// result of its function `compute_layout`. Numbers are written with as many digits as
/// identify a 32-bit value, so that they can be compared exactly.
///
/// One line of the Rust renderer was changed for the recording: bars that the source leaves
/// open were in the random order of a hash map, and are in the order of the ids here.
enum SequenceRecordings {
    /// The file takes a while to decode, so it is read once.
    private static let recordings = Result {
        try load(from: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Sequence/layouts.json"))
    }

    static func load() throws -> [RecordedSequence] {
        try recordings.get()
    }

    static func load(from file: URL) throws -> [RecordedSequence] {
        try JSONDecoder().decode([RecordedSequence].self, from: Data(contentsOf: file))
    }

    /// The recording of one diagram of the Rust test suite.
    static func fixture(_ name: String) throws -> RecordedSequence {
        try XCTUnwrap(load().first { $0.name == name }, name)
    }
}

/// A diagram with its settings and its layout.
struct RecordedSequence: Decodable {
    struct Break: Decodable {
        var at: String
        var value: String
        var errors: [String]
    }

    var name: String
    var source: String
    /// `mermaidDefault`, or nothing for the modern theme.
    var theme: String?
    var fontSize: Float?
    var lineHeight: Float?
    var maxLabelChars: Int?
    var fastMetrics: Bool?
    var aspectRatio: Float?
    var graph: RecordedSequenceGraph
    var layout: RecordedSequenceLayout
    /// The rules that the layout breaks.
    var errors: [String]
    /// The rules that it breaks when one number is replaced.
    var breaks: [Break]?

    var renderTheme: Theme {
        var theme: Theme = theme == "mermaidDefault" ? .mermaidDefault : .modern
        if let fontSize { theme.fontSize = fontSize }
        return theme
    }

    var config: LayoutConfig {
        var config = LayoutConfig()
        if let lineHeight { config.labelLineHeight = lineHeight }
        if let maxLabelChars { config.maxLabelWidthChars = maxLabelChars }
        if let fastMetrics { config.fastTextMetrics = fastMetrics }
        config.preferredAspectRatio = aspectRatio
        return config
    }

    func computedLayout() throws -> Layout {
        try SequenceLayoutEngine.layout(of: graph.graph(), theme: renderTheme, config: config)
    }
}

// MARK: - Graph

struct RecordedSequenceGraph: Decodable {
    struct Node: Decodable {
        var id, label, shape: String
    }

    struct Edge: Decodable {
        var from, to, style: String
        var label, startLabel, endLabel: String?
    }

    struct Section: Decodable {
        var label: String?
        var range: [Int]
    }

    struct Frame: Decodable {
        var kind: String
        var range: [Int]
        var sections: [Section]
    }

    struct Note: Decodable {
        var position, label: String
        var participants: [String]
        var index: Int
    }

    struct Activation: Decodable {
        var participant, kind: String
        var index: Int
    }

    struct Box: Decodable {
        var label, color: String?
        var participants: [String]
    }

    var nodes: [Node]
    var edges: [Edge]?
    var participants: [String]
    var frames: [Frame]?
    var notes: [Note]?
    var activations: [Activation]?
    var autonumber: Int?
    var boxes: [Box]?
    var classDefs, nodeStyles: [String: RecordedWholeLayout.Style]?
    var nodeClasses: [String: [String]]?
    var nodeLinks: [String: RecordedWholeLayout.Link]?
    var edgeStyles: [String: RecordedWholeLayout.LineStyle]?
    var edgeStyleDefault: RecordedWholeLayout.LineStyle?

    func graph() throws -> Graph {
        var graph = Graph()
        graph.kind = .sequence
        graph.direction = .leftRight
        for node in nodes {
            graph.ensureNode(
                node.id, label: node.label, shape: try RoutingRecordings.shape(named: node.shape)
            )
        }
        graph.edges = try (edges ?? []).map {
            var edge = RankingFixtures.edge(
                $0.from, $0.to, style: try RankingFixtures.value($0.style, of: [.solid, .dotted])
            )
            edge.label = $0.label
            edge.startLabel = $0.startLabel
            edge.endLabel = $0.endLabel
            return edge
        }
        graph.sequenceParticipants = participants
        graph.sequenceFrames = try (frames ?? []).map { try $0.frame() }
        graph.sequenceNotes = try (notes ?? []).map {
            SequenceNote(
                position: try SequenceNotePosition(recorded: $0.position),
                participants: $0.participants, label: $0.label, index: $0.index
            )
        }
        graph.sequenceActivations = try (activations ?? []).map {
            SequenceActivation(
                participant: $0.participant, index: $0.index,
                kind: try RankingFixtures.value($0.kind, of: [.activate, .deactivate])
            )
        }
        graph.sequenceAutonumber = autonumber
        graph.sequenceBoxes = (boxes ?? []).map {
            SequenceBox(label: $0.label, color: $0.color, participants: $0.participants)
        }
        addStyles(to: &graph)
        return graph
    }

    private func addStyles(to graph: inout Graph) {
        graph.classDefs = (classDefs ?? [:]).mapValues(\.value)
        graph.nodeStyles = (nodeStyles ?? [:]).mapValues(\.value)
        graph.nodeClasses = nodeClasses ?? [:]
        graph.nodeLinks = (nodeLinks ?? [:]).mapValues {
            NodeLink(url: $0.url, title: $0.title, target: $0.target)
        }
        for (index, style) in edgeStyles ?? [:] {
            if let index = Int(index) { graph.edgeStyles[index] = style.value }
        }
        graph.edgeStyleDefault = edgeStyleDefault?.value
    }
}

private extension RecordedSequenceGraph.Frame {
    func frame() throws -> SequenceFrame {
        SequenceFrame(
            kind: try SequenceFrameKind(recorded: kind),
            sections: sections.map {
                SequenceFrameSection(label: $0.label, startIdx: $0.range[0], endIdx: $0.range[1])
            },
            startIdx: range[0], endIdx: range[1]
        )
    }
}

extension SequenceFrameKind {
    static let all: [SequenceFrameKind] = [.alt, .opt, .loop, .par, .rect, .critical, .break]

    init(recorded name: String) throws {
        self = try RankingFixtures.value(name, of: Self.all)
    }
}

extension SequenceNotePosition {
    init(recorded name: String) throws {
        self = try RankingFixtures.value(name, of: [.leftOf, .rightOf, .over])
    }
}

private extension RecordedWholeLayout.Style {
    var value: NodeStyle {
        NodeStyle(
            fill: fill, stroke: stroke, textColor: textColor, strokeWidth: strokeWidth,
            strokeDasharray: strokeDasharray, lineColor: lineColor
        )
    }
}

private extension RecordedWholeLayout.LineStyle {
    var value: EdgeStyleOverride {
        EdgeStyleOverride(
            stroke: stroke, strokeWidth: strokeWidth, dasharray: dasharray, labelColor: labelColor
        )
    }
}
