// SequenceLayoutEngine.swift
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

/// Lays out sequence diagrams: participants side by side, messages from top to bottom.
enum SequenceLayoutEngine {

    /// What every step of the layout reads.
    struct Input {
        let graph: Graph
        let theme: Theme
        /// The settings of the caller, with labels wrapped after at most 14 characters.
        let config: LayoutConfig
        let metrics: SequenceMetrics

        init(_ graph: Graph, theme: Theme, config: LayoutConfig) {
            self.graph = graph
            self.theme = theme
            var config = config
            config.maxLabelWidthChars = min(config.maxLabelWidthChars, 14)
            self.config = config
            metrics = SequenceMetrics(theme: theme)
        }

        func measure(_ text: String) -> TextBlock {
            LayoutText.measureLabel(text, theme: theme, config: config)
        }
    }

    /// The finished layout of the sequence diagram `graph`, labels included.
    ///
    /// Messages and the list of participants may name participants without a node.
    static func layout(of graph: Graph, theme: Theme, config: LayoutConfig) throws -> Layout {
        var layout = try computeSequenceLayout(
            normalizeGraph(graph), theme: theme, config: config
        )
        // `config.preferredAspectRatio` is for node-and-edge diagrams only.
        try resolveSequenceLabelPositions(in: &layout, theme: theme)
        // A label can reach past everything else.
        finalizeSequenceLayoutBounds(&layout)
        return layout
    }

    /// Place everything but the labels of the messages, which have no anchor yet.
    ///
    /// - Throws: `MermaidError.internalFailure` when a participant or the end of a message
    ///   has no node, see `normalizeGraph`, and `CancellationError`.
    static func computeSequenceLayout(
        _ graph: Graph, theme: Theme, config: LayoutConfig
    ) throws -> Layout {
        let input = Input(graph, theme: theme, config: config)
        let participants = allParticipants(of: graph)
        let labels = try MessageLabels(input)
        let nodes = try placeActors(participants, labels: labels, input)
        let actors = participants.compactMap { nodes[$0] }
        let ends = try messageEnds(input, nodes: nodes)
        let actorHeight = actors.first?.height ?? actorHeight(labelHeight: 0, input)

        let rows = try placeRows(input, nodes: nodes, labels: labels, top: actorHeight)
        let frames = try placeFrames(input, nodes: nodes, ends: ends, rows: rows)
        let bottom = lifelineEnd(input, rows: rows, top: actorHeight)
        let footboxes = actors.map { actor in
            var footbox = actor
            footbox.y = bottom
            return footbox
        }
        var layout = Layout(
            kind: graph.kind, nodes: nodes,
            edges: try routeMessages(input, ends: ends, rows: rows, labels: labels),
            subgraphs: [], width: 1, height: 1,
            diagram: .sequence(SequenceData(
                lifelines: actors.map {
                    Lifeline(id: $0.id, x: laneCenter($0), y1: actorHeight, y2: bottom)
                },
                footboxes: footboxes,
                boxes: try placeBoxes(
                    input, nodes: nodes, footboxes: footboxes, lifelineEnd: bottom
                ),
                frames: frames, notes: rows.notes,
                activations: try placeActivations(
                    input, nodes: nodes, rows: rows, lifelineStart: actorHeight
                ),
                numbers: numberMessages(input, ends: ends, rows: rows)
            ))
        )
        finalizeSequenceLayoutBounds(&layout)
        return layout
    }

    /// Where the lifelines end: below the last message and every note.
    private static func lifelineEnd(_ input: Input, rows: MessageRows, top: Float) -> Float {
        var last = rows.messageYs.last ?? (top + input.metrics.baseSpacing)
        for note in rows.notes { last = Float.maximum(last, note.y + note.height) }
        return last + input.metrics.footboxGap
    }

    // MARK: Graph

    /// `graph` with a node for every id that a message or the list of participants names.
    static func normalizeGraph(_ graph: Graph) -> Graph {
        var normalized = GraphNormalization.normalizeGraphForLayout(graph)
        for id in graph.sequenceParticipants where !normalized.nodes.contains(id) {
            normalized.ensureNode(id)
        }
        return normalized
    }

    /// The participants from left to right: those listed, then the other nodes.
    private static func allParticipants(of graph: Graph) -> [String] {
        let listed = Set(graph.sequenceParticipants)
        return graph.sequenceParticipants + graph.nodes.keys.filter { !listed.contains($0) }
    }
}
