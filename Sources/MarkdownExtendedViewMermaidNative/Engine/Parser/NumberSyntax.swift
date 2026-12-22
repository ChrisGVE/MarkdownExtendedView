// NumberSyntax.swift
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

/// Reads numbers in the exact syntax of the Rust renderer, which is narrower
/// than that of Swift: `Float("0x1p3")` and `Int("-0")` succeed in Swift only.
enum NumberSyntax {
    /// Read a decimal number, `inf`, `infinity` or `nan`, with an optional sign.
    /// The words are recognised in any ASCII case. No surrounding whitespace.
    static func float(_ text: ScalarText) -> Float? {
        isDecimal(text) ? Float(text.string) : special(text)
    }

    /// Read a non-negative integer with an optional `+`.
    static func index(_ text: ScalarText) -> Int? {
        let digits = text.first == "+" ? text.dropFirst() : text
        guard !digits.isEmpty, digits.allSatisfy(isDigit) else { return nil }
        return Int(digits.string)
    }

    static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        ("0"..."9").contains(scalar)
    }

    /// Whether `text` is digits with an optional sign, decimal point and
    /// exponent. At least one digit must stand before the exponent.
    static func isDecimal(_ text: ScalarText) -> Bool {
        let unsigned = droppingSign(text)
        let integer = unsigned.prefix(while: isDigit)
        var rest = unsigned.dropFirst(integer.count)
        var digitCount = integer.count
        if rest.first == "." {
            let fraction = rest.dropFirst().prefix(while: isDigit)
            digitCount += fraction.count
            rest = rest.dropFirst(1 + fraction.count)
        }
        guard digitCount > 0 else { return false }
        guard let mark = rest.first else { return true }
        guard mark == "e" || mark == "E" else { return false }
        let exponent = droppingSign(rest.dropFirst())
        return !exponent.isEmpty && exponent.allSatisfy(isDigit)
    }

    private static func special(_ text: ScalarText) -> Float? {
        let word = droppingSign(text)
        let isNegative = text.first == "-"
        if word.equalsIgnoringASCIICase("nan") { return .nan }
        if word.equalsIgnoringASCIICase("inf") || word.equalsIgnoringASCIICase("infinity") {
            return isNegative ? -.infinity : .infinity
        }
        return nil
    }

    private static func droppingSign(_ text: ScalarText) -> ScalarText {
        text.first == "+" || text.first == "-" ? text.dropFirst() : text
    }
}
