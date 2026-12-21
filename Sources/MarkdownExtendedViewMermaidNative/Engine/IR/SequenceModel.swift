// SequenceModel.swift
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

/// The keyword that opened a frame.
enum SequenceFrameKind: Equatable, Sendable {
    case alt
    case opt
    case loop
    case par
    case rect
    case critical
    case `break`
}

/// A block drawn around a run of messages, such as `alt` or `loop`.
///
/// `startIdx` and `endIdx` delimit the messages covered, the end excluded.
struct SequenceFrame: Equatable, Sendable {
    var kind: SequenceFrameKind
    /// The branches of the frame; one when it has no `else` or `and`.
    var sections: [SequenceFrameSection]
    var startIdx: Int
    var endIdx: Int
}

/// One branch of a frame, covering messages `startIdx` up to but excluding `endIdx`.
struct SequenceFrameSection: Equatable, Sendable {
    var label: String?
    var startIdx: Int
    var endIdx: Int
}

/// Where a note stands relative to its participants.
enum SequenceNotePosition: Equatable, Sendable {
    case leftOf
    case rightOf
    case over
}

/// A note placed between messages.
struct SequenceNote: Equatable, Sendable {
    var position: SequenceNotePosition
    var participants: [String]
    var label: String
    /// Number of messages that precede it, which is the index of the next one.
    var index: Int
}

/// Whether an activation bar begins or ends.
enum SequenceActivationKind: Equatable, Sendable {
    case activate
    case deactivate
}

/// The start or end of a participant's activation bar.
struct SequenceActivation: Equatable, Sendable {
    var participant: String
    /// Number of messages that precede it, which is the index of the next one.
    var index: Int
    var kind: SequenceActivationKind
}

/// A coloured box grouping participants.
struct SequenceBox: Equatable, Sendable {
    var label: String?
    var color: String?
    var participants: [String]
}
