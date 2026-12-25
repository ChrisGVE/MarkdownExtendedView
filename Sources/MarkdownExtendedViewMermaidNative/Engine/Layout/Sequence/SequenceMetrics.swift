// SequenceMetrics.swift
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

/// Sizes and distances of a sequence diagram, which grow with the font.
struct SequenceMetrics {
    let actorMinWidth: Float
    let actorMinHeight: Float
    let actorPadY: Float
    /// Smallest distance between the centres of two neighbouring participants.
    let lanePitch: Float
    /// Smallest space between the boxes of two neighbouring participants.
    let minLaneGap: Float
    /// Smallest distance between two messages.
    let baseSpacing: Float
    let noteGapY: Float
    let noteGapX: Float
    let notePaddingX: Float
    let notePaddingY: Float
    let laneSidePadX: Float
    /// Space between the last message or note and the participant boxes at the bottom.
    let footboxGap: Float

    init(theme: Theme) {
        let font = Float.maximum(theme.fontSize, 1)
        actorMinWidth = Float.maximum(font * 9.375, 150)
        actorMinHeight = Float.maximum(font * 4.0625, 65)
        actorPadY = Float.maximum(font * 0.75, 12)
        lanePitch = Float.maximum(font * 12.5, 200)
        minLaneGap = Float.maximum(font * 3.125, 50)
        baseSpacing = Float.maximum(font * 2.875, 46)
        noteGapY = Float.maximum(font * 0.625, 10)
        noteGapX = Float.maximum(font * 1.5625, 25)
        notePaddingX = Float.maximum(font * 1, 15)
        notePaddingY = Float.maximum(font * 0.55, 6)
        laneSidePadX = Float.maximum(font * 1.5625, 25)
        footboxGap = Float.maximum(font * 1.375, 22)
    }
}
