// UnicodeWidth.swift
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

/// Classifies characters by width.
///
/// Both ways of measuring text, by glyph advances and by calibrated factors, use
/// this one classification, so they agree on pictures and their modifiers.
///
/// Text is walked by Unicode scalar, as in the Rust renderer. `Character` would
/// not do: it joins sequences that are measured separately here.
enum UnicodeWidth {

    /// How wide a cluster of scalars is.
    enum Cluster: Equatable, Sendable {
        /// One em: a picture, a flag, a keycap or a family joined into one picture.
        case wide
        /// Nothing: a modifier that follows no picture.
        case zeroWidth
    }

    /// The cluster that starts at `index`, and the index just past it.
    ///
    /// The kinds are tried in this order: keycap, flag, picture with its joined
    /// pictures and modifiers, modifier alone. The result is `nil` for any other
    /// character, ideographs included: for those a glyph of the font, when there
    /// is one, is a better measure than one em.
    static func cluster(
        in scalars: [Unicode.Scalar], at index: Int
    ) -> (width: Cluster, end: Int)? {
        guard scalars.indices.contains(index) else { return nil }
        let scalar = scalars[index]

        if isKeycapStarter(scalar), let end = keycapEnd(in: scalars, at: index) {
            return (.wide, end)
        }
        if isRegionalIndicator(scalar),
           index + 1 < scalars.count, isRegionalIndicator(scalars[index + 1]) {
            return (.wide, index + 2)
        }
        if isEmojiWide(scalar) {
            return (.wide, pictureEnd(in: scalars, at: index))
        }
        if isEmojiModifier(scalar) {
            return (.zeroWidth, index + 1)
        }
        return nil
    }

    /// Whether every character of `text` is ASCII.
    static func isASCII(_ text: String) -> Bool {
        text.utf8.allSatisfy { $0 < 0x80 }
    }

    /// The end of a keycap: its starter, a variation selector that may be left
    /// out, and U+20E3.
    private static func keycapEnd(in scalars: [Unicode.Scalar], at index: Int) -> Int? {
        var end = index + 1
        if end < scalars.count, scalars[end] == "\u{FE0F}" {
            end += 1
        }
        guard end < scalars.count, scalars[end] == "\u{20E3}" else { return nil }
        return end + 1
    }

    /// The end of a picture with the pictures joined to it and their modifiers.
    private static func pictureEnd(in scalars: [Unicode.Scalar], at index: Int) -> Int {
        var end = index + 1
        while end < scalars.count {
            if scalars[end] == "\u{200D}",
               end + 1 < scalars.count, isEmojiWide(scalars[end + 1]) {
                end += 2
            } else if isEmojiModifier(scalars[end]) {
                end += 1
            } else {
                break
            }
        }
        return end
    }
}
