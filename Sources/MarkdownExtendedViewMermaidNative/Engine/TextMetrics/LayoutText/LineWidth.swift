// LineWidth.swift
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

    /// The width of `text` on one line in the font of `theme`, for charts.
    ///
    /// Every character counts as 0.55 times the font size when the font is unusable.
    static func lineWidth(_ text: String, fontSize: Float, theme: Theme) -> Float {
        TextMeasurer.shared.width(of: text, fontSize: fontSize, fontFamily: theme.fontFamily)
            ?? Float(text.unicodeScalars.count) * fontSize * 0.55
    }
}
