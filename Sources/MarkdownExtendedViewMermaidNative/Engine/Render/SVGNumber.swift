// SVGNumber.swift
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

/// How many digits follow the decimal point of a number written to an SVG.
enum SVGDecimalPlaces: Int, CaseIterable, Sendable {
    case zero = 0
    case one = 1
    case two = 2
    case three = 3
    case six = 6
    case ten = 10

    /// Ten to the power of the number of places.
    fileprivate var scale: UInt64 {
        switch self {
        case .zero: return 1
        case .one: return 10
        case .two: return 100
        case .three: return 1_000
        case .six: return 1_000_000
        case .ten: return 10_000_000_000
        }
    }
}

/// Writes `Float` values as decimal text, in ASCII and in any locale alike.
///
/// The Rust renderer writes its numbers with `{:.N}` or with `to_string()`. The
/// two functions here give the same characters for every input. Neither ever
/// writes an exponent, and both keep the sign of a negative zero.
enum SVGNumber {
    /// Append `value` rounded to `places` decimals.
    ///
    /// The exact binary value is rounded, and a tie goes to the even digit, so
    /// 0.125 becomes `0.12` and 0.375 becomes `0.38`.
    static func append(_ value: Float, places: SVGDecimalPlaces, to bytes: inout [UInt8]) {
        guard appendSpecialOrSign(of: value, to: &bytes) else { return }
        let (significand, exponent) = binaryParts(of: value)
        if exponent >= 0 {
            appendInteger(significand, shiftedBy: exponent, to: &bytes)
            guard places != .zero else { return }
            bytes.append(point)
            bytes.append(contentsOf: repeatElement(zero, count: places.rawValue))
        } else {
            let units = roundedShift(significand * places.scale, by: -exponent)
            appendDigits(of: units, fraction: places.rawValue, to: &bytes)
        }
    }

    /// Append the fewest digits that still read back as `value`.
    static func appendShortest(_ value: Float, to bytes: inout [UInt8]) {
        guard appendSpecialOrSign(of: value, to: &bytes) else { return }
        guard value != 0 else {
            bytes.append(zero)
            return
        }
        // `description` picks the same digits but may write an exponent. Take its
        // digits and the position of the point, then lay the number out again.
        var digits: [UInt8] = []
        var pointPosition = 0
        var seenPoint = false
        var text = value.magnitude.description.utf8.makeIterator()
        while let byte = text.next(), byte != UInt8(ascii: "e") {
            if byte == point {
                seenPoint = true
            } else if byte != zero || !digits.isEmpty {
                digits.append(byte)
                if !seenPoint { pointPosition += 1 }
            } else if seenPoint {
                pointPosition -= 1
            }
        }
        pointPosition += readExponent(&text)
        while digits.last == zero { digits.removeLast() }

        let decimals = digits.count - pointPosition
        if let units = unitsRoundedUpFromTie(value, decimals: decimals) {
            appendDigits(of: units, fraction: decimals, to: &bytes)
        } else {
            appendPlain(digits, pointPosition: pointPosition, to: &bytes)
        }
    }

    private static let zero = UInt8(ascii: "0")
    private static let point = UInt8(ascii: ".")

    /// Append the text of a value that is not finite, or the sign of a finite one.
    /// Return whether digits must follow.
    private static func appendSpecialOrSign(of value: Float, to bytes: inout [UInt8]) -> Bool {
        if value.isNaN {
            bytes.append(contentsOf: "NaN".utf8)
            return false
        }
        if value.sign == .minus { bytes.append(UInt8(ascii: "-")) }
        if value.isInfinite {
            bytes.append(contentsOf: "inf".utf8)
            return false
        }
        return true
    }

    /// The integers for which the magnitude of the finite `value` is
    /// `significand` times two to the power of `exponent`.
    private static func binaryParts(of value: Float) -> (significand: UInt64, exponent: Int) {
        let stored = Int(value.exponentBitPattern)
        let implicitBit: UInt32 = stored == 0 ? 0 : 1 << 23
        return (UInt64(value.significandBitPattern | implicitBit), max(stored, 1) - 150)
    }

    /// `value` in units of its last decimal, rounded up, when it lies exactly
    /// midway between two numbers with that many decimals; `nil` otherwise.
    ///
    /// Such numbers are equally close to `value`. Swift takes the even one and Rust
    /// the larger one: 2240.15625 is `2240.1562` in Swift and `2240.1563` in Rust.
    private static func unitsRoundedUpFromTie(_ value: Float, decimals: Int) -> UInt64? {
        let (significand, exponent) = binaryParts(of: value)
        let twos = significand.trailingZeroBitCount
        // The value lies midway when twice its number of units is odd, so when all
        // factors of two in `significand * 2^exponent * 10^decimals * 2` cancel out.
        guard decimals > 0, twos + exponent + decimals + 1 == 0 else { return nil }
        // Fits in a word: the shortest text of a `Float` has at most 9 digits.
        let doubledUnits = (0..<decimals).reduce(significand >> UInt64(twos)) { product, _ in product * 5 }
        return (doubledUnits + 1) / 2
    }

    /// `value` divided by two to the power of `shift`, with ties to even.
    ///
    /// `value` is below 2^63, so the result of a shift by 64 or more is 0.
    private static func roundedShift(_ value: UInt64, by shift: Int) -> UInt64 {
        guard shift < 64 else { return 0 }
        let quotient = value >> UInt64(shift)
        let remainder = value - (quotient << UInt64(shift))
        let half: UInt64 = 1 << UInt64(shift - 1)
        let roundsUp = remainder > half || (remainder == half && quotient % 2 == 1)
        return roundsUp ? quotient + 1 : quotient
    }

    /// Append the digits of `value`, the last `fraction` of them after a decimal
    /// point.
    private static func appendDigits(of value: UInt64, fraction: Int, to bytes: inout [UInt8]) {
        let start = bytes.count
        var rest = value
        var written = 0
        while rest > 0 || written <= fraction {
            if written == fraction, fraction > 0 { bytes.append(point) }
            bytes.append(zero + UInt8(rest % 10))
            rest /= 10
            written += 1
        }
        bytes[start...].reverse()
    }

    /// Append `significand` times two to the power of `shift`, exactly.
    private static func appendInteger(_ significand: UInt64, shiftedBy shift: Int, to bytes: inout [UInt8]) {
        // The significand has 24 bits, so 40 more still fit in a word.
        let direct = min(shift, 40)
        let start = bytes.count
        appendDigits(of: significand << UInt64(direct), fraction: 0, to: &bytes)
        // Beyond that, double the decimal text; at most 64 rounds are needed.
        for _ in direct..<shift {
            var carry: UInt8 = 0
            for index in (start..<bytes.count).reversed() {
                let doubled = (bytes[index] - zero) * 2 + carry
                bytes[index] = zero + doubled % 10
                carry = doubled / 10
            }
            if carry > 0 { bytes.insert(zero + carry, at: start) }
        }
    }

    /// Read what follows the `e` of an exponent; 0 when nothing does.
    private static func readExponent(_ text: inout String.UTF8View.Iterator) -> Int {
        var magnitude = 0
        var isNegative = false
        while let byte = text.next() {
            if byte == UInt8(ascii: "-") {
                isNegative = true
            } else if byte != UInt8(ascii: "+") {
                magnitude = magnitude * 10 + Int(byte - zero)
            }
        }
        return isNegative ? -magnitude : magnitude
    }

    /// Append `digits` with the point after the first `pointPosition` of them,
    /// filling up with zeros on either side.
    private static func appendPlain(_ digits: [UInt8], pointPosition: Int, to bytes: inout [UInt8]) {
        if pointPosition <= 0 {
            bytes.append(zero)
            bytes.append(point)
            bytes.append(contentsOf: repeatElement(zero, count: -pointPosition))
            bytes.append(contentsOf: digits)
        } else if pointPosition >= digits.count {
            bytes.append(contentsOf: digits)
            bytes.append(contentsOf: repeatElement(zero, count: pointPosition - digits.count))
        } else {
            bytes.append(contentsOf: digits[..<pointPosition])
            bytes.append(point)
            bytes.append(contentsOf: digits[pointPosition...])
        }
    }
}
