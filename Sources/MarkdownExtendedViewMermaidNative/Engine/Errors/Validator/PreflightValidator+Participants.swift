// PreflightValidator+Participants.swift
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

extension PreflightValidator {
    /// Check that the messages of a sequence diagram name declared participants.
    ///
    /// Mermaid declares a participant on its first use. An author who declares some
    /// explicitly most likely meant to declare all, so a name missing from the
    /// declarations is then taken for a typing error.
    static func checkSequenceParticipants(_ lines: [ScalarText]) throws {
        guard isSequenceDiagram(lines) else { return }
        let declared = declaredParticipants(in: lines)
        guard !declared.isEmpty else { return }
        let known = Set(declared)
        for (index, raw) in lines.enumerated() {
            let line = raw.trimmed()
            guard !line.hasPrefix("%%"), let ends = messageEnds(in: line) else { continue }
            for name in [ends.from.trimmed(), ends.to.trimmed()]
            where !name.isEmpty && !known.contains(name) {
                throw MermaidParseError.unknownParticipant(
                    name: name.string, line: index + 1,
                    candidates: candidates(for: name, among: declared)
                )
            }
        }
    }

    /// Whether the first line that is neither blank nor a comment starts with
    /// `sequenceDiagram`, in any case.
    private static func isSequenceDiagram(_ lines: [ScalarText]) -> Bool {
        let first = lines.lazy.map { $0.trimmed() }.first { !$0.isEmpty && !$0.hasPrefix("%%") }
        return first.flatMap { dropping(keyword: "sequencediagram", from: $0) } != nil
    }

    /// The names declared by `participant` and `actor` lines, in source order. A
    /// line `participant A as Alice` declares both names.
    private static func declaredParticipants(in lines: [ScalarText]) -> [ScalarText] {
        lines.flatMap { raw -> [ScalarText] in
            let line = raw.trimmed()
            guard let declaration = line.dropping(prefix: "participant ")
                ?? line.dropping(prefix: "actor ")
            else { return [] }
            let names = declaration.trimmed()
            guard let (name, alias) = names.splitOnce(" as ") else { return names.isEmpty ? [] : [names] }
            return [name.trimmed(), alias.trimmed()].filter { !$0.isEmpty }
        }
    }

    /// The arrows of messages. A longer one stands before those it contains.
    private static let messageArrows = ["-->>", "--x", "--)", "-->", "->>", "->", "-x", "-)"]

    /// What stands on the two sides of the arrow of a message, or `nil` when the
    /// line has none. The text of the message is left out.
    private static func messageEnds(in line: ScalarText) -> (from: ScalarText, to: ScalarText)? {
        let ends = line.prefix { $0 != ":" }
        for arrow in messageArrows {
            if let (from, to) = ends.splitOnce(arrow) { return (from, to) }
        }
        return nil
    }

    /// Up to three declared names that `name` starts with or that start with it,
    /// ignoring ASCII case.
    private static func candidates(for name: ScalarText, among declared: [ScalarText]) -> [String] {
        let target = name.asciiLowercased()
        return declared.lazy.filter { candidate in
            let other = candidate.asciiLowercased()
            return other.starts(with: target) || target.starts(with: other)
        }.prefix(3).map(\.string)
    }
}
