// JSON5Reader.swift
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

/// Reads JSON5, the relaxed JSON of `%%{init: ...}%%` directives: comments,
/// trailing commas, unquoted keys, single quotes and more. See <https://json5.org>.
///
/// It accepts and refuses the same texts as the `json5` crate of the Rust
/// renderer, with one exception: nesting is limited to `maxDepth`, where the crate
/// has no limit and exhausts the stack.
struct JSON5Reader {
    /// Most objects and arrays that may be open at once. The `serde_json` crate
    /// uses the same number.
    static let maxDepth = 128

    let text: ScalarText
    var position: Int
    private var depth = 0

    private init(_ text: ScalarText) {
        self.text = text
        position = text.startIndex
    }

    /// Read `text`, which must hold one value and nothing else.
    ///
    /// - Throws: `JSON5Error`.
    static func value(from text: ScalarText) throws -> JSONValue {
        var reader = JSON5Reader(text)
        let value = try reader.readValue()
        try reader.skipSpace()
        guard reader.peek() == nil else {
            throw reader.error("trailing characters", at: reader.position)
        }
        return value
    }

    // MARK: Values

    private mutating func readValue() throws -> JSONValue {
        try skipSpace()
        guard let next = peek() else { throw JSON5Error(message: "EOF parsing value") }
        switch next {
        case "n":
            try expect("null", kind: "null")
            return .null
        case "t":
            try expect("true", kind: "bool")
            return .bool(true)
        case "f":
            try expect("false", kind: "bool")
            return .bool(false)
        case "\"", "'":
            return .string(try readString())
        case "+", "-", ".", "I", "N", "0"..."9":
            return try readNumber()
        case "[":
            return try nested { try $0.readArray() }
        case "{":
            return try nested { try $0.readObject() }
        default:
            throw error("expected value", at: position)
        }
    }

    /// Run `body` one level deeper. An error that knows no position gets that of
    /// the bracket opening this level.
    private mutating func nested(
        _ body: (inout JSON5Reader) throws -> JSONValue
    ) throws -> JSONValue {
        let start = position
        guard depth < Self.maxDepth else { throw error("recursion limit exceeded", at: start) }
        depth += 1
        defer { depth -= 1 }
        do {
            position += 1
            return try body(&self)
        } catch let failure as JSON5Error where failure.position == nil {
            throw error(failure.message, at: start)
        }
    }

    private mutating func readArray() throws -> JSONValue {
        var elements: [JSONValue] = []
        while try !readEnd("]", isFirst: elements.isEmpty, kind: "array") {
            elements.append(try readValue())
        }
        return .array(elements)
    }

    private mutating func readObject() throws -> JSONValue {
        var members: [String: JSONValue] = [:]
        while try !readEnd("}", isFirst: members.isEmpty, kind: "object") {
            let key = try readKey()
            try skipSpace()
            guard let colon = next() else { throw JSON5Error(message: "EOF parsing object") }
            guard colon == ":" else { throw error("expected colon", at: position - 1) }
            members[key] = try readValue()
        }
        return .object(members)
    }

    /// Read what stands between two elements: a comma, or the closing bracket.
    ///
    /// - Returns: whether the closing bracket was read.
    private mutating func readEnd(
        _ close: Unicode.Scalar, isFirst: Bool, kind: String
    ) throws -> Bool {
        try skipSpace()
        if !isFirst && peek() != close {
            guard let separator = next() else { throw JSON5Error(message: "EOF parsing \(kind)") }
            guard separator == "," else { throw error("expected comma", at: position - 1) }
            try skipSpace()
        }
        guard peek() == close else { return false }
        position += 1
        return true
    }

    private mutating func readKey() throws -> String {
        guard let first = peek() else { throw JSON5Error(message: "EOF parsing object") }
        return first == "\"" || first == "'" ? try readString() : try readIdentifier()
    }

    /// Read the letters of `word`. `kind` names what was expected in errors.
    mutating func expect(_ word: String, kind: String) throws {
        for expected in word.unicodeScalars {
            guard let scalar = next() else { throw JSON5Error(message: "EOF parsing \(kind)") }
            guard scalar == expected else { throw error("expected \(kind)", at: position - 1) }
        }
    }

    // MARK: Scanning

    func peek() -> Unicode.Scalar? {
        position < text.endIndex ? text[position] : nil
    }

    mutating func next() -> Unicode.Scalar? {
        guard let scalar = peek() else { return nil }
        position += 1
        return scalar
    }

    func error(_ message: String, at offset: Int) -> JSON5Error {
        JSON5Error(message: message, position: .init(of: offset, in: text))
    }

    /// Skip whitespace and comments. A `/*` comment may lack its end.
    private mutating func skipSpace() throws {
        while let scalar = peek() {
            if Self.isSpace(scalar) {
                position += 1
            } else if scalar == "/" {
                position += 1
                try skipComment()
            } else {
                return
            }
        }
    }

    private mutating func skipComment() throws {
        guard let mark = next() else { throw JSON5Error(message: "EOF parsing comment") }
        switch mark {
        case "/":
            while let scalar = next(), !Self.isLineEnd(scalar) {}
        case "*":
            while let scalar = next() {
                if scalar == "*" && peek() == "/" {
                    position += 1
                    return
                }
            }
        default:
            throw error("expected comment", at: position - 1)
        }
    }

    /// Whether JSON5 counts `scalar` as whitespace. The set differs from Unicode's.
    static func isSpace(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "\u{9}"..."\u{D}", " ", "\u{A0}", "\u{2028}", "\u{2029}", "\u{FEFF}":
            return true
        default:
            return !scalar.isASCII && scalar.properties.generalCategory == .spaceSeparator
        }
    }

    static func isLineEnd(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "\n", "\r", "\u{2028}", "\u{2029}": return true
        default: return false
        }
    }
}
