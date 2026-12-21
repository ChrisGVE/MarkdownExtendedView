// SequenceLayoutTypes.swift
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

/// The positioned content of a sequence diagram.
struct SequenceData: Equatable, Sendable {
    var lifelines: [Lifeline]
    /// The participant boxes repeated at the bottom.
    var footboxes: [NodeLayout]
    var boxes: [SequenceBoxLayout]
    var frames: [SequenceFrameLayout]
    var notes: [SequenceNoteLayout]
    var activations: [SequenceActivationLayout]
    var numbers: [SequenceNumberLayout]
}

/// The vertical line under a participant.
struct Lifeline: Equatable, Sendable {
    /// Id of the participant.
    var id: String
    var x: Float
    var y1: Float
    var y2: Float
}

/// A text block centred on a point.
struct SequenceLabel: Equatable, Sendable {
    var x: Float
    var y: Float
    var text: TextBlock
}

/// A positioned frame such as `alt` or `loop`.
struct SequenceFrameLayout: Equatable, Sendable {
    var kind: SequenceFrameKind
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    /// The tab holding the frame keyword.
    var labelBox: LayoutRect
    var label: SequenceLabel
    var sectionLabels: [SequenceLabel]
    /// The `y` of each line between two sections.
    var dividers: [Float]
}

/// A positioned box grouping participants.
struct SequenceBoxLayout: Equatable, Sendable {
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var label: TextBlock?
    var color: String?
}

/// A positioned note.
struct SequenceNoteLayout: Equatable, Sendable {
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var label: TextBlock
    var position: SequenceNotePosition
    var participants: [String]
    /// Number of messages that precede the note.
    var index: Int
}

/// A positioned activation bar.
struct SequenceActivationLayout: Equatable, Sendable {
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var participant: String
    /// Nesting level; an outermost bar is at 0.
    var depth: Int
}

/// The number drawn beside a message.
struct SequenceNumberLayout: Equatable, Sendable {
    var x: Float
    var y: Float
    var value: Int
}
