// PreflightValidator.swift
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

/// Looks for the most common mistakes before a source is parsed.
///
/// The parsers ignore much of what they do not understand. These checks report the
/// mistakes an author makes most often, with their place in the source. A source
/// that passes them can still fail to parse.
enum PreflightValidator {
    /// Report the first mistake found in `source`. The checks run one after the
    /// other, so this need not be the mistake nearest to the start.
    ///
    /// - Throws: `MermaidParseError`.
    static func validate(_ source: ScalarText) throws {
        let lines = source.lines()
        try checkDirectives(lines)
        let isSequence = DiagramKindDetector.kind(of: source) == .sequence
        try checkSubgraphBalance(lines, isSequence: isSequence)
        try checkLeadingArrows(lines)
        try checkClickQuotes(lines)
        try checkSequenceParticipants(lines)
    }

    // MARK: Directives

    /// Check that every `%%{...}%%` directive is complete and that the settings of
    /// `init` are JSON5. Directives with another name pass.
    private static func checkDirectives(_ lines: [ScalarText]) throws {
        for (index, raw) in lines.enumerated() {
            guard let rest = raw.trimmedStart().dropping(prefix: "%%{") else { continue }
            func failure(_ directive: String, _ reason: String) -> MermaidParseError {
                .invalidDirective(
                    line: index + 1, col: firstColumn(of: raw), directive: directive, reason: reason
                )
            }
            guard let inside = rest.trimmedEnd().dropping(suffix: "}%%") else {
                throw failure("unknown", "missing closing '}%%' fence")
            }
            guard let (name, body) = inside.splitOnce(":") else {
                throw failure("unknown", "missing ':' between directive name and body")
            }
            guard name.trimmed().equals("init") else { continue }
            guard !body.allSatisfy(\.isSpace) else { throw failure("init", "empty body") }
            do {
                _ = try JSON5Reader.value(from: body.trimmed())
            } catch let error as JSON5Error {
                throw failure("init", "JSON parse error: \(error)")
            }
        }
    }

    /// Check the directives above the line that is read as the header of the diagram.
    ///
    /// A directive that goes on in the next line hides the real header: that next line
    /// is taken for it, and the kind of the diagram is not recognised.
    static func checkDirectivesAboveHeader(of source: ScalarText) throws {
        let lines = source.lines()
        var isInFrontMatter = false
        let header = lines.firstIndex { raw in
            let line = raw.trimmed()
            if line.equals("---") {
                isInFrontMatter.toggle()
                return false
            }
            return !isInFrontMatter && !line.isEmpty && !line.hasPrefix("%%")
        }
        try checkDirectives(Array(lines[..<(header ?? lines.endIndex)]))
    }

    // MARK: Subgraphs

    /// Check that every `subgraph` has an `end` and every `end` a `subgraph`.
    ///
    /// In a sequence diagram, `end` closes the innermost block such as `loop`, `alt` or
    /// `box` as well. The Rust renderer knows only subgraphs here and refuses such a
    /// diagram, although its parser reads it. That is the one intended difference; a
    /// block without an `end` passes in both, as the parser closes it at the end.
    private static func checkSubgraphBalance(_ lines: [ScalarText], isSequence: Bool) throws {
        /// The line of each open `subgraph`, and `nil` for each block of a sequence.
        var openedAt: [Int?] = []
        for (index, raw) in lines.enumerated() {
            let line = raw.trimmed()
            if opensSubgraph(line) {
                openedAt.append(index + 1)
            } else if isSequence && SequenceStatement.opensBlock(line) {
                openedAt.append(nil)
            } else if closesSubgraph(line) {
                guard openedAt.isEmpty else {
                    openedAt.removeLast()
                    continue
                }
                throw MermaidParseError.unexpectedToken(
                    line: index + 1, col: firstColumn(of: raw),
                    found: "end", expected: "matching subgraph"
                )
            }
        }
        if let outermost = openedAt.lazy.compactMap({ $0 }).first {
            throw MermaidParseError.unclosedSubgraph(openedAt: outermost)
        }
    }

    private static func opensSubgraph(_ line: ScalarText) -> Bool {
        guard let rest = dropping(keyword: "subgraph", from: line) else { return false }
        return rest.isEmpty || rest.first == " " || rest.first == "\t"
    }

    private static func closesSubgraph(_ line: ScalarText) -> Bool {
        guard let rest = dropping(keyword: "end", from: line) else { return false }
        return rest.isEmpty || rest.first == " " || rest.first == "\t" || rest.hasPrefix("%%")
    }

    /// `line` after `keyword`, matched without regard to ASCII case.
    static func dropping(keyword: String, from line: ScalarText) -> ScalarText? {
        let length = keyword.unicodeScalars.count
        return line.prefix(length).equalsIgnoringASCIICase(keyword) ? line.dropFirst(length) : nil
    }

    // MARK: Arrows

    /// Check that no line starts with an arrow, which leaves it without a source.
    private static func checkLeadingArrows(_ lines: [ScalarText]) throws {
        for (index, raw) in lines.enumerated() {
            let line = raw.trimmedStart()
            guard startsWithArrow(line) else { continue }
            throw MermaidParseError.unexpectedToken(
                line: index + 1, col: firstColumn(of: raw),
                found: line.prefix { !$0.isSpace }.string, expected: "node identifier"
            )
        }
    }

    /// Whether `line` starts with an arrow. A `<` or `>` must stand among its first
    /// 16 UTF-8 bytes, which keeps out rows of dashes.
    private static func startsWithArrow(_ line: ScalarText) -> Bool {
        guard let first = line.first, ["-", "=", "~", ".", "<"].contains(first) else { return false }
        let run = line.prefix { ["-", "=", "~", ".", "<", ">", "o", "x"].contains($0) }
        guard run.contains(where: { ["-", "=", "<", ">"].contains($0) }) else { return false }
        var byteCount = 0
        for scalar in line where byteCount < 16 {
            if scalar == "<" || scalar == ">" { return true }
            byteCount += UTF8.width(scalar)
        }
        return false
    }

    // MARK: Links

    /// Check that the double quotes of every `click` line come in pairs.
    private static func checkClickQuotes(_ lines: [ScalarText]) throws {
        for (index, raw) in lines.enumerated() {
            let line = raw.trimmedStart()
            guard line.hasPrefix("click ") || line.hasPrefix("click\t"),
                  let quote = line.firstIndex(of: "\""),
                  !line.lazy.filter({ $0 == "\"" }).count.isMultiple(of: 2)
            else { continue }
            throw MermaidParseError.unexpectedToken(
                line: index + 1, col: quote - raw.startIndex + 1,
                found: "\"", expected: "matching double quote"
            )
        }
    }

    /// The column, from 1, of the first scalar of `line` that is not whitespace;
    /// 1 when there is none.
    private static func firstColumn(of line: ScalarText) -> Int {
        (line.firstIndex { !$0.isSpace } ?? line.startIndex) - line.startIndex + 1
    }
}
