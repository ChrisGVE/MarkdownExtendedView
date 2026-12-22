// ScalarText.swift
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

/// A stretch of source text, as Unicode scalars.
///
/// The parser works on scalars because `Character` groups several of them: it
/// would treat `"\r\n"`, or a letter and the accent that follows it, as one unit
/// and miss the syntax inside. Positions are integers, so slicing costs nothing.
typealias ScalarText = ArraySlice<Unicode.Scalar>

extension Unicode.Scalar {
    /// Whether the scalar has the Unicode property `White_Space`.
    var isSpace: Bool {
        if isASCII { return value == 0x20 || (0x09...0x0D).contains(value) }
        return properties.isWhitespace
    }

    /// Whether the scalar can be part of a word: a letter, a mark, a decimal
    /// digit, a connector such as `_`, or a joiner.
    var isWord: Bool {
        if isASCII { return isASCIIAlphanumeric || self == "_" }
        if properties.isAlphabetic || properties.isJoinControl { return true }
        switch properties.generalCategory {
        case .nonspacingMark, .spacingMark, .enclosingMark, .decimalNumber, .connectorPunctuation:
            return true
        default:
            return false
        }
    }

    var isASCIIAlphanumeric: Bool {
        switch self {
        case "a"..."z", "A"..."Z", "0"..."9": return true
        default: return false
        }
    }

    /// `A`...`Z` lower-cased; any other scalar unchanged.
    var asciiLowercased: Unicode.Scalar {
        guard ("A"..."Z").contains(self) else { return self }
        return Unicode.Scalar(UInt8(value) + 0x20)
    }
}

extension ArraySlice where Element == Unicode.Scalar {
    init(_ string: String) {
        self = Array(string.unicodeScalars)[...]
    }

    var string: String {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: self)
        return String(view)
    }

    // MARK: Trimming

    func trimmedStart() -> ScalarText {
        drop(while: \.isSpace)
    }

    func trimmedEnd() -> ScalarText {
        guard let last = lastIndex(where: { !$0.isSpace }) else { return prefix(0) }
        return self[startIndex...last]
    }

    func trimmed() -> ScalarText {
        trimmedStart().trimmedEnd()
    }

    /// The text without the run of `scalar` at either end.
    func trimmed(of scalar: Unicode.Scalar) -> ScalarText {
        let rest = drop { $0 == scalar }
        guard let last = rest.lastIndex(where: { $0 != scalar }) else { return rest.prefix(0) }
        return rest[rest.startIndex...last]
    }

    /// The text without any repetition of `suffix` at its end.
    func trimmedEnd(of suffix: String) -> ScalarText {
        var rest = self
        while let shorter = rest.dropping(suffix: suffix) { rest = shorter }
        return rest
    }

    // MARK: Matching

    func hasPrefix(_ prefix: String) -> Bool {
        starts(with: prefix.unicodeScalars)
    }

    func hasSuffix(_ suffix: String) -> Bool {
        reversed().starts(with: suffix.unicodeScalars.reversed())
    }

    func equals(_ string: String) -> Bool {
        elementsEqual(string.unicodeScalars)
    }

    /// Whether the text is `string`, ignoring ASCII case. `string` is lower-case.
    func equalsIgnoringASCIICase(_ string: String) -> Bool {
        lazy.map(\.asciiLowercased).elementsEqual(string.unicodeScalars)
    }

    /// The text after `prefix`, or `nil` when it does not start with it.
    func dropping(prefix: String) -> ScalarText? {
        hasPrefix(prefix) ? dropFirst(prefix.unicodeScalars.count) : nil
    }

    /// The text before `suffix`, or `nil` when it does not end with it.
    func dropping(suffix: String) -> ScalarText? {
        guard !suffix.isEmpty, hasSuffix(suffix) else { return nil }
        return dropLast(suffix.unicodeScalars.count)
    }

    /// Where `needle` first occurs.
    func firstRange(of needle: String) -> Range<Int>? {
        let pattern = Array(needle.unicodeScalars)
        guard let head = pattern.first else { return nil }
        var from = startIndex
        while let found = self[from...].firstIndex(of: head) {
            if self[found...].starts(with: pattern) { return found..<(found + pattern.count) }
            from = found + 1
        }
        return nil
    }

    func asciiLowercased() -> ScalarText {
        map(\.asciiLowercased)[...]
    }

    // MARK: Splitting

    /// The runs of text between whitespace.
    func words() -> [ScalarText] {
        split(whereSeparator: \.isSpace)
    }

    /// The pieces between separators, empty ones included. At most `limit` pieces
    /// are returned; the last one keeps any separators left.
    func pieces(
        limit: Int = .max,
        separatedBy isSeparator: (Unicode.Scalar) -> Bool
    ) -> [ScalarText] {
        split(maxSplits: limit - 1, omittingEmptySubsequences: false, whereSeparator: isSeparator)
    }

    /// The text before and after the first occurrence of `separator`.
    func splitOnce(_ separator: String) -> (before: ScalarText, after: ScalarText)? {
        guard let range = firstRange(of: separator) else { return nil }
        return (self[..<range.lowerBound], self[range.upperBound...])
    }

    /// The lines of the text, without their line ends.
    ///
    /// A line ends with a line feed, or a carriage return and a line feed. A
    /// carriage return alone does not end one. The text after the last line end
    /// is a line only when it is not empty.
    func lines() -> [ScalarText] {
        var lines: [ScalarText] = []
        var rest = self
        while let feed = rest.firstIndex(of: "\n") {
            let line = rest[..<feed]
            lines.append(line.last == "\r" ? line.dropLast() : line)
            rest = rest[(feed + 1)...]
        }
        if !rest.isEmpty { lines.append(rest) }
        return lines
    }
}
