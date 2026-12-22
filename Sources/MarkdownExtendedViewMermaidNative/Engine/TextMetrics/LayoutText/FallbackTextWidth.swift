// FallbackTextWidth.swift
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

    /// The width of `text` estimated with the calibrated factors.
    ///
    /// Unlike the font, this gives a width to tabs and line feeds too.
    static func fallbackTextWidth(_ text: String, fontSize: Float) -> Float {
        let scalars = Array(text.unicodeScalars)
        var width: Float = 0
        var index = 0
        while index < scalars.count {
            if let cluster = UnicodeWidth.cluster(in: scalars, at: index) {
                width += cluster.width == .wide ? 1 : 0
                index = cluster.end
                continue
            }
            width += charWidthFactor(of: scalars[index])
            index += 1
        }
        return width * fontSize
    }
}
