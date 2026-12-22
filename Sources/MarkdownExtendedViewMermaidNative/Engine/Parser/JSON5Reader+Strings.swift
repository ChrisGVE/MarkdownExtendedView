// JSON5Reader+Strings.swift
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
    // MARK: Strings

    /// Read a string in single or double quotes. The opening quote is next.
    mutating func readString() throws -> String {
        guard let quote = next() else { throw JSON5Error(message: "EOF parsing string") }
        var result = String.UnicodeScalarView()
        while let scalar = next() {
            if scalar == quote { return String(result) }
            if scalar == "\n" || scalar == "\r" {
                throw error("line terminator in string", at: position - 1)
            }
            if scalar == "\\" {
                if let escaped = try readEscape() { result.append(escaped) }
            } else {
                result.append(scalar)
            }
        }
        throw JSON5Error(message: "EOF parsing string")
    }

    /// Read an escape sequence after its backslash.
    ///
    /// - Returns: the scalar it stands for, or `nil` for an escaped line end,
    ///   which continues the string on the next line.
    private mutating func readEscape() throws -> Unicode.Scalar? {
        let start = position - 1
        guard let scalar = next() else { throw Self.unfinishedEscape }
        switch scalar {
        case "\r":
            if peek() == "\n" { position += 1 }
            return nil
        case "\n", "\u{2028}", "\u{2029}": return nil
        case "b": return "\u{8}"
        case "t": return "\t"
        case "n": return "\n"
        case "v": return "\u{B}"
        case "f": return "\u{C}"
        case "r": return "\r"
        case "0":
            if let digit = peek(), NumberSyntax.isDigit(digit) { throw invalidEscape(at: start) }
            return "\0"
        // JSON5 refuses `\9` too, the Rust renderer does not.
        case "1"..."8": throw invalidEscape(at: start)
        case "x": return Unicode.Scalar(try readHexDigits(2, start: start))
        case "u": return try readUnicodeEscape(start: start)
        default: return scalar
        }
    }

    /// Read the four digits of a `\u` escape, and the second escape of the pair
    /// when they are a UTF-16 surrogate.
    private mutating func readUnicodeEscape(start: Int) throws -> Unicode.Scalar {
        let first = try readHexDigits(4, start: start)
        if let scalar = Unicode.Scalar(first) { return scalar }
        for expected in "\\u".unicodeScalars {
            guard let scalar = next() else { throw Self.unfinishedEscape }
            guard scalar == expected else { throw invalidEscape(at: position - 1) }
        }
        let second = try readHexDigits(4, start: start)
        guard (0xD800..<0xDC00).contains(first), (0xDC00..<0xE000).contains(second),
              let scalar = Unicode.Scalar(0x10000 + ((first - 0xD800) << 10) + (second - 0xDC00))
        else {
            throw error("unpaired surrogate found: \(String(first, radix: 16))", at: start)
        }
        return scalar
    }

    private mutating func readHexDigits(_ count: Int, start: Int) throws -> UInt32 {
        var value: UInt32 = 0
        for _ in 0..<count {
            guard let scalar = next() else { throw Self.unfinishedEscape }
            guard let digit = Self.hexValue(scalar) else { throw invalidEscape(at: start) }
            value = value * 16 + digit
        }
        return value
    }

    static func hexValue(_ scalar: Unicode.Scalar) -> UInt32? {
        guard scalar.isASCII, let digit = Character(scalar).hexDigitValue else { return nil }
        return UInt32(digit)
    }

    private static let unfinishedEscape = JSON5Error(message: "EOF parsing escape sequence")

    private func invalidEscape(at offset: Int) -> JSON5Error {
        error("invalid escape sequence", at: offset)
    }

    // MARK: Unquoted keys

    /// Read an unquoted key, which follows the rules of ECMAScript 5.1.
    mutating func readIdentifier() throws -> String {
        let start = position
        var result = String.UnicodeScalarView()
        while let scalar = peek() {
            let offset = position
            var candidate = scalar
            if scalar == "\\" {
                position += 1
                guard let mark = next() else { break }
                guard mark == "u" else { throw invalidEscape(at: position - 1) }
                candidate = try readUnicodeEscape(start: offset)
            }
            if offset == start ? Self.canStartIdentifier(candidate) : Self.canBeInIdentifier(candidate) {
                if scalar != "\\" { position += 1 }
                result.append(candidate)
            } else if offset == start || scalar == "\\" {
                throw error("expected identifier", at: offset)
            } else {
                return String(result)
            }
        }
        throw JSON5Error(message: "EOF parsing identifier")
    }

    private static func canStartIdentifier(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter,
             .otherLetter, .letterNumber:
            return true
        default:
            return scalar == "$" || scalar == "_"
        }
    }

    private static func canBeInIdentifier(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .nonspacingMark, .spacingMark, .decimalNumber, .connectorPunctuation:
            return true
        default:
            return canStartIdentifier(scalar) || scalar == "\u{200C}" || scalar == "\u{200D}"
        }
    }
}
