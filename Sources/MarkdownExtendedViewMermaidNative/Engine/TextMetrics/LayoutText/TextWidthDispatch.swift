// TextWidthDispatch.swift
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

    /// The width of `text` on one line.
    ///
    /// `fastMetrics` selects the calibrated factors, for ASCII text only: other text
    /// is always measured with the font.
    static func textWidth(
        _ text: String,
        fontSize: Float,
        fontFamily: String,
        fastMetrics: Bool,
        measurer: TextMeasurer = .shared
    ) -> Float {
        if fastMetrics && UnicodeWidth.isASCII(text) {
            return fallbackTextWidth(text, fontSize: fontSize)
        }
        return measurer.width(of: text, fontSize: fontSize, fontFamily: fontFamily)
            ?? fallbackTextWidth(text, fontSize: fontSize)
    }

    /// The mean width of a character, used to turn a number of characters into a
    /// width.
    static func averageCharacterWidth(
        fontFamily: String,
        fontSize: Float,
        fastMetrics: Bool,
        measurer: TextMeasurer = .shared
    ) -> Float {
        let estimate = fontSize * 0.56
        if fastMetrics {
            return estimate
        }
        return measurer.averageCharacterWidth(fontFamily: fontFamily, fontSize: fontSize)
            ?? estimate
    }

    /// The width at which a label of `maxCharacters` average characters wraps.
    static func maxLabelWidth(
        maxCharacters: Int, fontSize: Float, fontFamily: String, fastMetrics: Bool
    ) -> Float {
        Float(max(maxCharacters, 1)) * averageCharacterWidth(
            fontFamily: fontFamily, fontSize: fontSize, fastMetrics: fastMetrics
        )
    }
}
