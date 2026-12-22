// Preprocessor.swift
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

/// The part of a source that the parser of one diagram kind reads.
struct PreprocessedSource {
    /// The lines that are neither blank nor comments, without their comments.
    var lines: [ScalarText] = []
    /// The settings of the last `%%{init: ...}%%` directive.
    var settings: JSONValue?
}

/// Prepares a source for the parsers.
enum Preprocessor {
    /// Remove blank lines, comments, directives and front matter, and trim the
    /// lines left.
    ///
    /// - Throws: `MermaidSyntaxError` when a directive cannot be read.
    static func trimmedLines(of source: ScalarText) throws -> PreprocessedSource {
        try preprocess(source) { _, trimmed in removingComment(from: trimmed).trimmed() }
    }

    /// Do the same but keep the indentation, which carries the structure of some
    /// diagram kinds.
    ///
    /// - Throws: `MermaidSyntaxError` when a directive cannot be read.
    static func indentedLines(of source: ScalarText) throws -> PreprocessedSource {
        try preprocess(source) { raw, _ in removingComment(from: raw).trimmedEnd() }
    }

    private static func preprocess(
        _ source: ScalarText,
        clean: (_ raw: ScalarText, _ trimmed: ScalarText) -> ScalarText
    ) throws -> PreprocessedSource {
        var result = PreprocessedSource()
        for raw in linesOutsideFrontMatter(of: source) {
            let trimmed = raw.trimmed()
            if let settings = try DirectiveReader.settings(in: trimmed) {
                result.settings = settings
                continue
            }
            if trimmed.hasPrefix("%%") { continue }
            let line = clean(raw, trimmed)
            if !line.allSatisfy(\.isSpace) { result.lines.append(line) }
        }
        return result
    }

    /// The lines of `source` that are not blank and not between two `---` lines.
    static func linesOutsideFrontMatter(of source: ScalarText) -> [ScalarText] {
        var isInFrontMatter = false
        return source.lines().filter { raw in
            let line = raw.trimmed()
            if line.isEmpty { return false }
            if line.equals("---") {
                isInFrontMatter.toggle()
                return false
            }
            return !isInFrontMatter
        }
    }

    /// `line` up to the first `%%` that is not inside quotes.
    static func removingComment(from line: ScalarText) -> ScalarText {
        var quote: Unicode.Scalar?
        for position in line.indices {
            let scalar = line[position]
            if let open = quote {
                if scalar == open { quote = nil }
            } else if scalar == "\"" || scalar == "'" {
                quote = scalar
            } else if scalar == "%" && line[position...].dropFirst().first == "%" {
                return line[..<position]
            }
        }
        return line
    }

    /// The statements of `line`: its parts between the `;` that stand outside
    /// brackets and quotes, trimmed, without the empty ones.
    static func statements(in line: ScalarText) -> [ScalarText] {
        var statements: [ScalarText] = []
        var start = line.startIndex
        var depth = 0
        var quote: Unicode.Scalar?
        var isEscaped = false
        for (position, scalar) in zip(line.indices, line) {
            if isEscaped {
                isEscaped = false
            } else if scalar == "\\" {
                isEscaped = true
            } else if let open = quote {
                if scalar == open { quote = nil }
            } else {
                switch scalar {
                case "\"", "'": quote = scalar
                case "[", "(", "{": depth += 1
                case "]", ")", "}": depth = max(0, depth - 1)
                case ";" where depth == 0:
                    statements.append(line[start..<position].trimmed())
                    start = position + 1
                default: break
                }
            }
        }
        statements.append(line[start...].trimmed())
        return statements.filter { !$0.isEmpty }
    }
}
