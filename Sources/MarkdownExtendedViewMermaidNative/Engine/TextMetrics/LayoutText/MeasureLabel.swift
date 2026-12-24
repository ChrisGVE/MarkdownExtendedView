// MeasureLabel.swift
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

    /// Measures a label in the font of `theme`, wrapped.
    ///
    /// Sizes below 16 px are measured as 16 px, because Mermaid sizes nodes that way
    /// whatever smaller size the theme asks for.
    static func measureLabel(_ text: String, theme: Theme, config: LayoutConfig) -> TextBlock {
        measureLabel(
            text,
            fontSize: Float.maximum(theme.fontSize, 16),
            config: config,
            wrap: true,
            fontFamily: theme.fontFamily
        )
    }

    /// Measures a label at `fontSize`, wrapped at the width that `config` sets.
    static func measureLabel(
        _ text: String, fontSize: Float, config: LayoutConfig, wrap: Bool, fontFamily: String
    ) -> TextBlock {
        let maxWidth = maxLabelWidth(
            maxCharacters: config.maxLabelWidthChars,
            fontSize: fontSize,
            fontFamily: fontFamily,
            fastMetrics: config.fastTextMetrics
        )
        return measureLabel(
            text, fontSize: fontSize, maxWidth: maxWidth, config: config, wrap: wrap,
            fontFamily: fontFamily
        )
    }

    /// Measures a label at `fontSize`, wrapped at `maxWidth` when `wrap` is set.
    ///
    /// The block is never narrower than its longest line would be in average
    /// characters, so a line of narrow letters still gets room.
    ///
    /// In a cancelled task the block can lack a part of the text. It must not be drawn;
    /// `GraphSVG` looks for a cancellation before every element.
    static func measureLabel(
        _ text: String,
        fontSize: Float,
        maxWidth: Float,
        config: LayoutConfig,
        wrap: Bool,
        fontFamily: String
    ) -> TextBlock {
        let fastMetrics = config.fastTextMetrics
        let maxWidth = Float.maximum(maxWidth, 1)
        var lines = splitLines(text)
        if wrap {
            lines = lines.flatMap {
                wrapLine(
                    $0, maxWidth: maxWidth, fontSize: fontSize, fontFamily: fontFamily,
                    fastMetrics: fastMetrics
                )
            }
        }
        if lines.isEmpty {
            lines.append("")
        }

        let longest = lines.map(\.unicodeScalars.count).max() ?? 1
        let widest = lines
            .map {
                textWidth(
                    $0, fontSize: fontSize, fontFamily: fontFamily, fastMetrics: fastMetrics
                )
            }
            .reduce(0, Float.maximum)
        let averageWidth = averageCharacterWidth(
            fontFamily: fontFamily, fontSize: fontSize, fastMetrics: fastMetrics
        )
        return TextBlock(
            lines: lines,
            width: Float.maximum(widest, Float(longest) * averageWidth),
            height: Float(lines.count) * fontSize * config.labelLineHeight
        )
    }
}
