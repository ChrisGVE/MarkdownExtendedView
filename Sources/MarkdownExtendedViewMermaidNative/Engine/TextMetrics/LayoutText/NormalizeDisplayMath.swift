// NormalizeDisplayMath.swift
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

    /// `text` with each `$$...$$` replaced by its plain text form.
    ///
    /// A `$$` without a partner stays, with everything after it.
    static func normalizeDisplayMath(_ text: ScalarText) -> ScalarText {
        let delimiter: ScalarText = ["$", "$"]
        var result = ScalarText()
        var position = 0
        while let start = firstIndex(of: delimiter, in: text, from: position) {
            result += text[position..<start]
            guard let end = firstIndex(of: delimiter, in: text, from: start + 2) else {
                result += text[start...]
                return result
            }
            result += PlainMathRenderer.render(ScalarText(text[(start + 2)..<end]))
            position = end + 2
        }
        result += text[position...]
        return result
    }
}
