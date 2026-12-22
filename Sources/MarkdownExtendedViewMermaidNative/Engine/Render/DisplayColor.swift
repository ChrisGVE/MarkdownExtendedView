// DisplayColor.swift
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

/// A CSS colour in a form that every SVG viewer draws alike.
///
/// Diagrams take colours from their authors and from themes in any CSS notation.
/// SVGView, which shows the diagrams, reads only most names, `rgb()` with commas and
/// hexadecimal colours of 3 or 6 digits. It draws others in black and may even stop
/// the app on an incomplete one. So the opacity is split off here, and what remains
/// is written in a form that it reads.
struct DisplayColor: Equatable, Sendable {
    /// `none`, a colour name, or a hexadecimal colour of 3 or 6 digits.
    let code: String
    /// From 0, invisible, to 1.
    let opacity: Float

    /// The colour that stands for text that names no known colour: a medium grey,
    /// which can be seen on a light and on a dark background, and on which both dark
    /// and light text can be read.
    static let unrecognized = DisplayColor(code: "#808080", opacity: 1)
    static let none = DisplayColor(code: "none", opacity: 1)

    private init(code: String, opacity: Float) {
        self.code = code
        self.opacity = opacity
    }

    /// Read `css`. A colour that is already in a suitable form stays as written.
    init(_ css: String) {
        let text = FloatText.trimmed(css[...])
        let lowercased = String(text).asciiLowercased()
        if lowercased == "none" || lowercased == "transparent" {
            self = .none
        } else if CSSColorNames.all.contains(lowercased) {
            self.init(code: CSSColorNames.replacements[lowercased] ?? String(text), opacity: 1)
        } else if text.hasPrefix("#") {
            self = Self.hexadecimal(text) ?? .unrecognized
        } else {
            self = Self.function(lowercased[...]) ?? .unrecognized
        }
    }

    // MARK: - Hexadecimal colours

    /// Read `#rgb`, `#rgba`, `#rrggbb` or `#rrggbbaa`.
    private static func hexadecimal(_ text: Substring) -> DisplayColor? {
        let digits = text.dropFirst()
        guard digits.utf8.allSatisfy({ hexDigits.contains($0) }) else { return nil }
        switch digits.utf8.count {
        case 3, 6:
            return DisplayColor(code: String(text), opacity: 1)
        case 4, 8:
            let length = digits.utf8.count / 4
            let alpha = digits.suffix(length)
            // One digit stands for itself twice.
            guard let value = UInt8(length == 1 ? alpha + alpha : alpha, radix: 16) else { return nil }
            return DisplayColor(code: "#" + digits.dropLast(length), opacity: Float(value) / 255)
        default:
            return nil
        }
    }

    private static let hexDigits = Set("0123456789abcdefABCDEF".utf8)

    // MARK: - Colour functions

    /// Read `rgb()`, `rgba()`, `hsl()` or `hsla()`, with commas or with spaces and a
    /// slash before the opacity.
    private static func function(_ text: Substring) -> DisplayColor? {
        guard let open = text.firstIndex(of: "("), text.last == ")" else { return nil }
        let name = FloatText.trimmed(text[..<open])
        let body = text[text.index(after: open)...].dropLast()

        let halves = body.split(separator: "/", omittingEmptySubsequences: false)
        guard halves.count <= 2 else { return nil }
        var parts = halves[0].contains(",")
            ? halves[0].split(separator: ",", omittingEmptySubsequences: false).map(FloatText.trimmed)
            : halves[0].split(whereSeparator: \.isWhitespace)
        if halves.count == 2 { parts.append(FloatText.trimmed(halves[1])) }
        guard parts.count == 3 || parts.count == 4 else { return nil }

        var opacity: Float = 1
        if parts.count == 4 {
            guard let value = number(parts[3], percentOf: 1) else { return nil }
            opacity = min(max(value, 0), 1)
        }
        let channels: [Float]?
        switch name {
        case "rgb", "rgba": channels = rgb(parts)
        case "hsl", "hsla": channels = hsl(parts)
        default: channels = nil
        }
        guard let channels else { return nil }
        let digits = channels.map { channel -> String in
            let value = Int(min(max(channel, 0), 255).rounded())
            return (value < 16 ? "0" : "") + String(value, radix: 16)
        }
        return DisplayColor(code: "#" + digits.joined(), opacity: opacity)
    }

    /// Red, green and blue from 0 to 255.
    private static func rgb(_ parts: [Substring]) -> [Float]? {
        let channels = parts.prefix(3).compactMap { number($0, percentOf: 255) }
        return channels.count == 3 ? channels : nil
    }

    /// Red, green and blue from 0 to 255 of a colour given by hue, saturation and
    /// lightness.
    private static func hsl(_ parts: [Substring]) -> [Float]? {
        guard let hue = degrees(parts[0]),
              let saturation = percent(parts[1]),
              let lightness = percent(parts[2])
        else { return nil }
        let range = saturation * min(lightness, 1 - lightness)
        // The formula of the CSS specification: each channel follows the hue in the
        // same way, a third of the circle apart.
        let offsets: [Float] = [0, 8, 4]
        return offsets.map { offset in
            let position = (offset + hue / 30).truncatingRemainder(dividingBy: 12)
            return 255 * (lightness - range * max(-1, min(position - 3, 9 - position, 1)))
        }
    }

    /// A hue from 0 to 360. Without a unit it is in degrees.
    private static func degrees(_ text: Substring) -> Float? {
        let units: [(name: String, degrees: Float)] = [
            ("deg", 1), ("grad", 0.9), ("rad", 180 / Float.pi), ("turn", 360), ("", 1),
        ]
        guard let unit = units.first(where: { text.hasSuffix($0.name) }),
              let value = number(text.dropLast(unit.name.count), percentOf: 360)
        else { return nil }
        let hue = (value * unit.degrees).truncatingRemainder(dividingBy: 360)
        // A huge number of turns has no remainder.
        guard hue.isFinite else { return nil }
        return hue < 0 ? hue + 360 : hue
    }

    /// A share from 0 to 1, written in percent with or without the sign.
    private static func percent(_ text: Substring) -> Float? {
        let digits = text.hasSuffix("%") ? text.dropLast() : text
        return number(digits, percentOf: 100).map { min(max($0 / 100, 0), 1) }
    }

    /// A finite number, or a percentage of `whole`. The word `none` is 0, as in CSS.
    private static func number(_ text: Substring, percentOf whole: Float) -> Float? {
        if text == "none" { return 0 }
        let isPercentage = text.hasSuffix("%")
        guard let value = FloatText.parse(isPercentage ? text.dropLast() : text), value.isFinite else { return nil }
        return isPercentage ? value / 100 * whole : value
    }
}

extension SVGMarkup.StringInterpolation {
    /// A `fill` attribute, and `fill-opacity` where the fill is not solid.
    ///
    /// `opacity` is applied in addition to that of the colour.
    mutating func appendInterpolation(fill color: String, opacity: Float = 1) {
        appendInterpolation(paint: "fill", color, opacity: opacity)
    }

    /// A `stroke` attribute, and `stroke-opacity` where the stroke is not solid.
    mutating func appendInterpolation(stroke color: String, opacity: Float = 1) {
        appendInterpolation(paint: "stroke", color, opacity: opacity)
    }

    private mutating func appendInterpolation(paint name: StaticString, _ css: String, opacity: Float) {
        let color = DisplayColor(css)
        appendInterpolation("\(name)=\"\(attribute: color.code)\"" as SVGMarkup)
        let combined = color.opacity * opacity
        if color != .none, combined != 1 {
            appendInterpolation(" \(name)-opacity=\"\(combined)\"" as SVGMarkup)
        }
    }
}
