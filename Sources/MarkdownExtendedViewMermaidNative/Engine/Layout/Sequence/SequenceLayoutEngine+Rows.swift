// SequenceLayoutEngine+Rows.swift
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

extension SequenceLayoutEngine {

    /// The measured labels of every message.
    struct MessageLabels {
        private(set) var center: [TextBlock?] = []
        private(set) var start: [TextBlock?] = []
        private(set) var end: [TextBlock?] = []

        init(_ input: Input) throws {
            for edge in input.graph.edges {
                try Task.checkCancellation()
                center.append(edge.label.map(input.measure))
                start.append(edge.startLabel.map(input.measure))
                end.append(edge.endLabel.map(input.measure))
            }
        }

        /// The height of the tallest label of each message.
        var heights: [Float] {
            center.indices.map { index in
                [center[index], start[index], end[index]].reduce(0) {
                    Float.maximum($0, $1?.height ?? 0)
                }
            }
        }
    }

    /// Everything that is stacked from top to bottom.
    struct MessageRows {
        /// The y of every message.
        var messageYs: [Float] = []
        var notes: [SequenceNoteLayout] = []

        /// The y of the message at `index`, or nothing past the last one.
        func messageY(_ index: Int) -> Float? {
            messageYs.indices.contains(index) ? messageYs[index] : nil
        }
    }

    /// Stack the messages and the notes below `top`.
    static func placeRows(
        _ input: Input, nodes: SortedMap<String, NodeLayout>, labels: MessageLabels, top: Float
    ) throws -> MessageRows {
        let count = input.graph.edges.count
        var notes = [[SequenceNote]](repeating: [], count: count + 1)
        for note in input.graph.sequenceNotes {
            notes[min(max(note.index, 0), count)].append(note)
        }
        let spaces = spaceForFrames(input)
        let heights = labels.heights

        var rows = MessageRows()
        var cursor = top
        for index in 0...count {
            for note in notes[index] {
                try Task.checkCancellation()
                cursor += input.metrics.noteGapY
                let placed = placeNote(note, y: cursor, nodes: nodes, input)
                cursor += placed.height
                rows.notes.append(placed)
            }
            if index < count {
                try Task.checkCancellation()
                let height = Float.maximum(
                    input.metrics.baseSpacing, heights[index] + input.theme.fontSize * 1.25
                )
                cursor += spaces[index] + height
                rows.messageYs.append(cursor)
            }
        }
        return rows
    }

    /// The space to leave before each message, for the borders and labels of frames.
    private static func spaceForFrames(_ input: Input) -> [Float] {
        let spacing = input.metrics.baseSpacing
        var spaces = [Float](repeating: 0, count: input.graph.edges.count)
        func add(_ space: Float, before index: Int) {
            if spaces.indices.contains(index) { spaces[index] += space }
        }
        for frame in input.graph.sequenceFrames {
            add(spacing, before: frame.startIdx)
            for section in frame.sections.dropFirst() { add(spacing, before: section.startIdx) }
            add(spacing * 0.25, before: frame.endIdx)
        }
        return spaces
    }

    /// Place a note beside the lifeline of its first participant, or over all of them.
    private static func placeNote(
        _ note: SequenceNote, y: Float, nodes: SortedMap<String, NodeLayout>, _ input: Input
    ) -> SequenceNoteLayout {
        let metrics = input.metrics
        let label = input.measure(note.label)
        var width = Float.maximum(label.width + metrics.notePaddingX * 2, metrics.actorMinWidth)
        let centers = note.participants.compactMap { nodes[$0].map(laneCenter) }
        let first = centers.first ?? 0
        let minX = centers.reduce(centers.isEmpty ? 0 : .infinity, Float.minimum)
        let maxX = centers.reduce(centers.isEmpty ? 0 : -.infinity, Float.maximum)
        if note.position == .over, note.participants.count > 1 {
            width = Float.maximum(width, abs(maxX - minX) + metrics.noteGapX * 2)
        }
        let x: Float
        switch note.position {
        case .leftOf: x = first - metrics.noteGapX - width
        case .rightOf: x = first + metrics.noteGapX
        case .over: x = (minX + maxX) / 2 - width / 2
        }
        return SequenceNoteLayout(
            x: x, y: y, width: width, height: label.height + metrics.notePaddingY * 2,
            label: label, position: note.position, participants: note.participants,
            index: note.index
        )
    }
}
