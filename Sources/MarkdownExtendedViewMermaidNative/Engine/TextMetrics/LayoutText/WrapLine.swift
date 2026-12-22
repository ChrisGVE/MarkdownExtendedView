// WrapLine.swift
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

extension LayoutText {

    /// `line` broken between words so that each part fits `maxWidth`.
    ///
    /// A line that fits is returned unchanged. A word wider than `maxWidth` gets a
    /// line of its own and is never broken. A line of nothing but white space that
    /// does not fit gives no line at all.
    static func wrapLine(
        _ line: String,
        maxWidth: Float,
        fontSize: Float,
        fontFamily: String,
        fastMetrics: Bool
    ) -> [String] {
        func width(_ text: String) -> Float {
            textWidth(text, fontSize: fontSize, fontFamily: fontFamily, fastMetrics: fastMetrics)
        }
        if width(line) <= maxWidth {
            return [line]
        }

        var lines: [String] = []
        var current = ""
        for word in words(in: ScalarText(line.unicodeScalars)).map({ string($0) }) {
            let candidate = current.isEmpty ? word : current + " " + word
            if width(candidate) > maxWidth {
                if !current.isEmpty {
                    lines.append(current)
                }
                current = word
            } else {
                current = candidate
            }
        }
        if !current.isEmpty {
            lines.append(current)
        }
        return lines
    }
}
