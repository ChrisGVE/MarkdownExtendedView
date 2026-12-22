// SplitLines.swift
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

    /// The lines of a label, without white space at their ends.
    ///
    /// A line ends at `<br>`, `<br/>`, a line feed, or the two characters `\n`.
    /// Display math is turned into plain text first.
    static func splitLines(_ text: String) -> [String] {
        var current = normalizeDisplayMath(ScalarText(text.unicodeScalars))
        for lineBreak in ["<br/>", "<br>", "\\n"] {
            current = replacing(ScalarText(lineBreak.unicodeScalars), with: ["\n"], in: current)
        }
        return current
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { string(trimming($0)) }
    }
}
