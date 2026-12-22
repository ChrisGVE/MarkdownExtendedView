// PieColors.swift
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

/// The slice colours of a pie chart.
enum PieColors {
    /// The 12 slice colours of a palette: its three main colours, then darker
    /// and hue-shifted variants of them.
    static func derived(primary: String, secondary: String, tertiary: String) -> [String] {
        [
            primary,
            secondary,
            tertiary,
            ColorMath.adjustColor(primary, lightness: -10),
            ColorMath.adjustColor(secondary, lightness: -10),
            ColorMath.adjustColor(tertiary, lightness: -10),
            ColorMath.adjustColor(primary, hue: 60, lightness: -10),
            ColorMath.adjustColor(primary, hue: -60, lightness: -10),
            ColorMath.adjustColor(primary, hue: 120),
            ColorMath.adjustColor(primary, hue: 60, lightness: -20),
            ColorMath.adjustColor(primary, hue: -60, lightness: -20),
            ColorMath.adjustColor(primary, hue: 120, lightness: -10),
        ]
    }
}
