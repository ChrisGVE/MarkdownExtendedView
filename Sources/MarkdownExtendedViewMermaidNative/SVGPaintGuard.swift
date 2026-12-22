// SVGPaintGuard.swift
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

import Foundation

/// Recognises colours in an SVG document on which SVGView stops the app.
///
/// SVGView reads colours without checking them. An incomplete one such as `rgb` or
/// `url()`, a number too large for an integer, or a `color` that refers to itself
/// ends the process. The author of a diagram can write any of these.
enum SVGPaintGuard {
    /// Stands for a colour that cannot be shown, as in the Swift engine.
    static let replacement = DisplayColor.unrecognized.code

    /// The properties that SVGView reads as colours.
    static let properties: Set<String> = ["fill", "stroke", "color", "stop-color"]

    // MARK: - What SVGView can read

    /// Whether SVGView reads `value` without stopping the app. The checks follow the
    /// steps of its colour parser.
    static func isSafe(_ value: String, for property: String) -> Bool {
        // It takes the identifier from between `url(#` and `)` by counting.
        if value.hasPrefix("url"), value.count < "url(#)".count { return false }

        let color = value.replacingOccurrences(of: " ", with: "")
        if color == "currentColor" {
            // The value of `color` is looked up again without end.
            return property != "color"
        }
        if color.hasPrefix("rgb") { return isSafeRGB(color) }

        // Anything else is read as a hexadecimal number and stored as a signed one.
        var number: UInt64 = 0
        Scanner(string: color.replacingOccurrences(of: "#", with: "")).scanHexInt64(&number)
        return number <= UInt64(Int64.max)
    }

    private static func isSafeRGB(_ color: String) -> Bool {
        guard color.count >= "rgb(".count else { return false }
        let channels = color.dropFirst("rgb(".count)
            .filter { $0 != "%" && $0 != ")" }
            .components(separatedBy: ",")
            .compactMap(Double.init)
        // Percentages are multiplied by 2.55 before they become integers. This limit
        // leaves room for that and is far beyond any meaningful channel.
        return channels.allSatisfy { $0.isFinite && abs($0) <= 1_000_000 }
    }
}
