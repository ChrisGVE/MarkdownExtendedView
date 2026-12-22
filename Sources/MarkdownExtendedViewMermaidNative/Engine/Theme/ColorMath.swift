// ColorMath.swift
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

/// Reads CSS colours and shifts them in the HSL colour space.
///
/// Only `hsl(...)`, `hsla(...)` and hexadecimal colours are understood. All
/// arithmetic is in `Float`, because the last printed decimals depend on it.
enum ColorMath {
    /// Hue in degrees, saturation and lightness in percent. A value read from
    /// text is not brought into range.
    struct HSL: Equatable {
        var hue: Float
        var saturation: Float
        var lightness: Float
    }

    /// `color` with the given amounts added, written as `hsl(...)`.
    ///
    /// Saturation and lightness stop at 0 and 100, and the hue wraps around.
    /// Text that is not a colour understood here is returned unchanged.
    static func adjustColor(
        _ color: String,
        hue deltaHue: Float = 0,
        saturation deltaSaturation: Float = 0,
        lightness deltaLightness: Float = 0
    ) -> String {
        guard let base = parseColorToHSL(color) else { return color }
        var hue = base.hue + deltaHue
        if hue < 0 {
            hue = hue.truncatingRemainder(dividingBy: 360) + 360
        } else if hue >= 360 {
            hue = hue.truncatingRemainder(dividingBy: 360)
        }
        let saturation = clampedPercent(base.saturation + deltaSaturation)
        let lightness = clampedPercent(base.lightness + deltaLightness)
        return "hsl(\(tenDecimals(hue)), \(tenDecimals(saturation))%, \(tenDecimals(lightness))%)"
    }

    /// The colour `color` names, or `nil` when it is neither HSL nor hexadecimal.
    static func parseColorToHSL(_ color: String) -> HSL? {
        let trimmed = FloatText.trimmed(color[...])
        if let hsl = parseHSL(trimmed) { return hsl }
        guard let rgb = parseHex(trimmed) else { return nil }
        return convertToHSL(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }

    // MARK: - Reading

    /// Read `hsl(h, s%, l%)`. Anything after the third number is ignored, which
    /// drops the alpha of `hsla`. The percent signs may be missing.
    private static func parseHSL(_ value: Substring) -> HSL? {
        let scalars = value.unicodeScalars
        guard let open = scalars.firstIndex(of: "("), let close = scalars.lastIndex(of: ")") else { return nil }
        let name = String(FloatText.trimmed(Substring(scalars[..<open]))).asciiLowercased()
        guard name == "hsl" || name == "hsla", open < close else { return nil }
        let parts = scalars[scalars.index(after: open)..<close]
            .split(separator: ",", maxSplits: 3, omittingEmptySubsequences: false)
        guard parts.count >= 3,
              let hue = FloatText.parse(FloatText.trimmed(Substring(parts[0]))),
              let saturation = parsePercent(Substring(parts[1])),
              let lightness = parsePercent(Substring(parts[2]))
        else { return nil }
        return HSL(hue: hue, saturation: saturation, lightness: lightness)
    }

    private static func parsePercent(_ text: Substring) -> Float? {
        var scalars = FloatText.trimmed(text).unicodeScalars
        while scalars.last == "%" { scalars.removeLast() }
        return FloatText.parse(Substring(scalars))
    }

    /// Read `#rgb`, `#rrggbb` or `#rrggbbaa` as components from 0 to 1.
    ///
    /// The last two digits of the long form, the alpha, are dropped unread.
    private static func parseHex(_ value: Substring) -> (red: Float, green: Float, blue: Float)? {
        var digits = Array(value.utf8)
        guard digits.first == UInt8(ascii: "#"), digits.allSatisfy({ $0 < 0x80 }) else { return nil }
        digits.removeFirst()
        switch digits.count {
        case 3: digits = digits.flatMap { [$0, $0] }
        case 6, 8: break
        default: return nil
        }
        guard let red = parseHexPair(digits[0], digits[1]),
              let green = parseHexPair(digits[2], digits[3]),
              let blue = parseHexPair(digits[4], digits[5])
        else { return nil }
        return (red / 255, green / 255, blue / 255)
    }

    /// The value of two hexadecimal digits. A plus sign may stand for the first,
    /// as in the number parser of the Rust renderer: `#+f+f+f` is `#0f0f0f`.
    private static func parseHexPair(_ first: UInt8, _ second: UInt8) -> Float? {
        guard let low = hexDigit(second) else { return nil }
        if first == UInt8(ascii: "+") { return Float(low) }
        guard let high = hexDigit(first) else { return nil }
        return Float(high * 16 + low)
    }

    private static func hexDigit(_ byte: UInt8) -> UInt8? {
        switch byte {
        case UInt8(ascii: "0")...UInt8(ascii: "9"): return byte - UInt8(ascii: "0")
        case UInt8(ascii: "a")...UInt8(ascii: "f"): return byte - UInt8(ascii: "a") + 10
        case UInt8(ascii: "A")...UInt8(ascii: "F"): return byte - UInt8(ascii: "A") + 10
        default: return nil
        }
    }

    // MARK: - Arithmetic

    private static func convertToHSL(red: Float, green: Float, blue: Float) -> HSL {
        let largest = max(red, max(green, blue))
        let smallest = min(red, min(green, blue))
        let lightness = (largest + smallest) / 2
        let spread = largest - smallest
        guard spread != 0 else { return HSL(hue: 0, saturation: 0, lightness: lightness * 100) }

        let saturation = spread / (1 - abs(2 * lightness - 1))
        var hue: Float
        if largest == red {
            hue = ((green - blue) / spread).truncatingRemainder(dividingBy: 6)
        } else if largest == green {
            hue = (blue - red) / spread + 2
        } else {
            hue = (red - green) / spread + 4
        }
        hue *= 60
        if hue < 0 { hue += 360 }
        return HSL(hue: hue, saturation: saturation * 100, lightness: lightness * 100)
    }

    /// `value` limited to 0...100. Not-a-number stays as it is.
    private static func clampedPercent(_ value: Float) -> Float {
        if value < 0 { return 0 }
        if value > 100 { return 100 }
        return value
    }

    /// `value` with ten decimals. Infinity cannot reach this point: the hue is
    /// reduced to a remainder and the other two are clamped.
    private static func tenDecimals(_ value: Float) -> String {
        value.isNaN ? "NaN" : String(format: "%.10f", Double(value))
    }
}
