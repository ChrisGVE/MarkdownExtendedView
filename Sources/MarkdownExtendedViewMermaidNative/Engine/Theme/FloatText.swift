// FloatText.swift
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

/// Reads decimal numbers from the text of a colour or a setting.
///
/// The accepted spellings are those of the Rust renderer. `Float(_:)` alone
/// accepts more, such as the hexadecimal `0x1p3`.
enum FloatText {
    /// The number `text` spells, or `nil`. Surrounding white space is refused.
    ///
    /// A number too large for `Float` is infinite and one too small is 0. The
    /// words `inf`, `infinity` and `nan` are numbers too, in any case.
    static func parse(_ text: Substring) -> Float? {
        var digits = text.utf8
        let isNegative = digits.first == UInt8(ascii: "-")
        if isNegative || digits.first == UInt8(ascii: "+") { digits.removeFirst() }
        switch String(Substring(digits)).asciiLowercased() {
        case "inf", "infinity": return isNegative ? -.infinity : .infinity
        case "nan": return .nan
        default: return isUnsignedDecimal(digits) ? Float(text) : nil
        }
    }

    /// `text` without the white space, in the Unicode sense, at its ends.
    static func trimmed(_ text: Substring) -> Substring {
        let scalars = text.unicodeScalars
        guard let first = scalars.firstIndex(where: { !$0.properties.isWhitespace }),
              let last = scalars.lastIndex(where: { !$0.properties.isWhitespace })
        else { return "" }
        return Substring(scalars[first...last])
    }

    /// Whether `text` is digits with an optional point and an optional exponent.
    /// The point may come first or last, but one digit must precede the exponent.
    private static func isUnsignedDecimal(_ text: Substring.UTF8View) -> Bool {
        var rest = text
        var digitCount = removeDigits(from: &rest)
        if rest.first == UInt8(ascii: ".") {
            rest.removeFirst()
            digitCount += removeDigits(from: &rest)
        }
        guard digitCount > 0 else { return false }
        guard let mark = rest.first else { return true }
        guard mark == UInt8(ascii: "e") || mark == UInt8(ascii: "E") else { return false }
        rest.removeFirst()
        if rest.first == UInt8(ascii: "+") || rest.first == UInt8(ascii: "-") { rest.removeFirst() }
        return removeDigits(from: &rest) > 0 && rest.isEmpty
    }

    /// Drop the leading digits of `text` and return how many there were.
    private static func removeDigits(from text: inout Substring.UTF8View) -> Int {
        let digits = text.prefix { (UInt8(ascii: "0")...UInt8(ascii: "9")).contains($0) }
        text = text[digits.endIndex...]
        return digits.count
    }
}
