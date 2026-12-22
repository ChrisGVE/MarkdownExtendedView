// JSON5Reader+Numbers.swift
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

extension JSON5Reader {
    /// Read a number. Its first scalar, a sign, digit, point or letter, is next.
    ///
    /// `Infinity` and `NaN`, which JSON cannot represent, give `null`.
    mutating func readNumber() throws -> JSONValue {
        let start = position
        let isNegative = peek() == "-"
        if isNegative || peek() == "+" { position += 1 }
        guard let first = next() else { throw Self.unfinishedNumber }
        switch first {
        case "I":
            try expect("nfinity", kind: "number")
            return .null
        case "N":
            try expect("aN", kind: "number")
            return .null
        case "0":
            return try readAfterZero(isNegative: isNegative, start: start)
        case ".", "1"..."9":
            return try readDecimal(isNegative: isNegative, start: start)
        default:
            throw error("expected number", at: position - 1)
        }
    }

    private static let unfinishedNumber = JSON5Error(message: "EOF parsing number")

    private mutating func readAfterZero(isNegative: Bool, start: Int) throws -> JSONValue {
        switch peek() {
        case "x", "X":
            position += 1
            return try readHexadecimal(isNegative: isNegative, start: start)
        case ".", "e", "E":
            return try readDecimal(isNegative: isNegative, start: start)
        case let digit? where NumberSyntax.isDigit(digit):
            throw error("leading zero", at: start)
        default:
            return .number(0)
        }
    }

    /// Read the rest of a decimal number, of which the first scalars are read.
    private mutating func readDecimal(isNegative: Bool, start: Int) throws -> JSONValue {
        while let scalar = peek(), Self.isInDecimal(scalar) { position += 1 }
        let literal = text[start..<position]
        guard literal.contains(where: { $0 == "." || $0 == "e" || $0 == "E" }) else {
            return try integer(literal, isNegative: isNegative, start: start)
        }
        guard NumberSyntax.isDecimal(literal), let value = Double(literal.string) else {
            throw error("invalid float literal", at: start)
        }
        return value.isFinite ? .number(value) : .null
    }

    private static func isInDecimal(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "+", "-", ".", "e", "E", "0"..."9": return true
        default: return false
        }
    }

    // MARK: Integers

    /// The largest magnitudes that the Rust renderer reads: those of `u128` for a
    /// positive integer and of `i128` for a negative one.
    private static let largestPositive = "340282366920938463463374607431768211455"
    private static let largestNegative = "170141183460469231731687303715884105728"

    private func integer(
        _ literal: ScalarText, isNegative: Bool, start: Int
    ) throws -> JSONValue {
        let unsigned = literal.first == "+" || isNegative ? literal.dropFirst() : literal
        let digits = unsigned.prefix(while: NumberSyntax.isDigit)
        let largest = isNegative ? Self.largestNegative : Self.largestPositive
        if exceeds(digits, largest) {
            let extreme = isNegative ? "small" : "large"
            throw error("number too \(extreme) to fit in target type", at: start)
        }
        guard digits.count == unsigned.count else {
            throw error("invalid digit found in string", at: start)
        }
        if isNegative, let value = Int64(literal.string) { return .number(Double(value)) }
        if !isNegative, let value = UInt64(digits.string) { return .number(Double(value)) }
        throw error("JSON number out of range", at: start)
    }

    /// Whether the integer `digits`, without leading zeros, is above `largest`.
    private func exceeds(_ digits: ScalarText, _ largest: String) -> Bool {
        let limit = largest.unicodeScalars
        if digits.count != limit.count { return digits.count > limit.count }
        return limit.lexicographicallyPrecedes(digits)
    }

    private mutating func readHexadecimal(isNegative: Bool, start: Int) throws -> JSONValue {
        guard let first = next() else { throw Self.unfinishedNumber }
        guard var value = Self.hexValue(first).map(UInt64.init) else {
            throw error("expected number", at: position - 1)
        }
        // Bits above the 64 that `value` holds. They only select the error.
        var overflow: UInt64 = 0
        while let scalar = peek(), let digit = Self.hexValue(scalar) {
            guard overflow >> 60 == 0 else {
                throw error("overflow parsing number", at: position)
            }
            position += 1
            overflow = overflow << 4 | value >> 60
            value = value << 4 | UInt64(digit)
        }
        let isAboveSigned = overflow > 1 << 63 || (overflow == 1 << 63 && value > 0)
        if isNegative && isAboveSigned {
            throw error("number too large to fit in target type", at: start)
        }
        let fits = overflow == 0 && (!isNegative || value <= 1 << 63)
        guard fits else { throw error("JSON number out of range", at: start) }
        return .number(isNegative ? -Double(value) : Double(value))
    }
}
