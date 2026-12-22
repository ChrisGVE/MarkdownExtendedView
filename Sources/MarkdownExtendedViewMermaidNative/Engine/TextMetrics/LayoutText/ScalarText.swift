// ScalarText.swift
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

/// Text edited as an array of Unicode scalars.
///
/// The string methods of Swift compare by `Character`, so they miss a match that is
/// followed by a combining mark, and see a carriage return with its line feed as one
/// character. The Rust renderer has neither effect.
typealias ScalarText = [Unicode.Scalar]

extension LayoutText {

    /// The position of the first `pattern` in `text` from `start` on.
    static func firstIndex(
        of pattern: ScalarText, in text: ScalarText, from start: Int = 0
    ) -> Int? {
        guard !pattern.isEmpty, text.count >= pattern.count else { return nil }
        let last = text.count - pattern.count
        guard start <= last else { return nil }
        return (start...last).first { position in
            text[position..<(position + pattern.count)].elementsEqual(pattern)
        }
    }

    /// `text` with every `pattern` replaced.
    static func replacing(
        _ pattern: ScalarText, with replacement: ScalarText, in text: ScalarText
    ) -> ScalarText {
        var result = ScalarText()
        var position = 0
        while let match = firstIndex(of: pattern, in: text, from: position) {
            result += text[position..<match]
            result += replacement
            position = match + pattern.count
        }
        result += text[position...]
        return result
    }

    /// The runs of `text` between white space.
    static func words(in text: ScalarText) -> [ScalarText] {
        text.split(whereSeparator: \.properties.isWhitespace).map(ScalarText.init)
    }

    /// `text` without the white space at both ends.
    static func trimming(_ text: ScalarText.SubSequence) -> ScalarText.SubSequence {
        let start = text.drop(while: \.properties.isWhitespace)
        guard let end = start.lastIndex(where: { !$0.properties.isWhitespace }) else {
            return []
        }
        return start[...end]
    }

    static func string<S: Sequence>(_ scalars: S) -> String where S.Element == Unicode.Scalar {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars)
        return String(view)
    }
}
