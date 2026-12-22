// SVGTypeface.swift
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

/// The font of all diagrams.
///
/// The view that shows a diagram takes the `font-family` attribute as the name of
/// one font. It does not read a list of families, and it ignores `font-weight`, so a
/// bold text has to name the bold font itself.
///
/// Labels are measured with DejaVu Sans, which is not installed on Apple devices.
/// Arial is, and its letters are narrower: text stays inside the space measured for
/// it, in bold too. Verdana resembles DejaVu Sans more, but its bold letters are far
/// wider.
enum SVGTypeface {
    static let regular: StaticString = "Arial"
    /// The PostScript name. Browsers on Apple platforms understand it as well.
    static let bold: StaticString = "Arial-BoldMT"
    /// Half the height of a lower-case letter, as a share of the font size.
    static let halfLetterHeight: Float = 0.2593
}
