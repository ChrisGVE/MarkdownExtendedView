// DirectiveReader.swift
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

/// Reads `%%{init: ...}%%` directives, which set options inside a diagram.
enum DirectiveReader {
    /// Read `line`, which must be trimmed.
    ///
    /// - Returns: the settings, or `nil` when the line is not a directive.
    /// - Throws: `MermaidSyntaxError` when it is one but cannot be read.
    static func settings(in line: ScalarText) throws -> JSONValue? {
        if let body = body(of: line) {
            guard let value = try? JSON5Reader.value(from: body) else {
                throw MermaidSyntaxError(
                    message: "invalid Mermaid init directive: could not parse JSON/JSON5 config"
                )
            }
            return value
        }
        if line.hasPrefix("%%{") && line.asciiLowercased().firstRange(of: "init") != nil {
            throw MermaidSyntaxError(message: "invalid Mermaid init directive syntax")
        }
        return nil
    }

    /// The `{...}` of a line `%%{init: {...}}%%`. Text may follow the directive.
    ///
    /// Where the line holds several `}}%%`, the last one ends the directive.
    private static func body(of line: ScalarText) -> ScalarText? {
        guard let name = line.dropping(prefix: "%%{")?.trimmedStart(),
              let separator = name.dropping(prefix: "init")?.trimmedStart(),
              let body = separator.dropping(prefix: ":")?.trimmedStart(),
              body.first == "{"
        else { return nil }

        var rest = body
        while let fence = rest.lastIndex(of: "}") {
            rest = rest[..<fence]
            guard body[fence...].hasPrefix("}%%") else { continue }
            let candidate = rest.trimmedEnd()
            if candidate.count > 1 && candidate.last == "}" { return candidate }
        }
        return nil
    }
}
