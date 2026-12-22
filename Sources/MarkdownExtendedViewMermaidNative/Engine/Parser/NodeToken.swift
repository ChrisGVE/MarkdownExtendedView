// NodeToken.swift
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

/// A node as it stands in a statement: `id`, `id[label]`, `id:::class`.
struct NodeToken: Equatable {
    var id: String
    /// `nil` when only the id is given.
    var label: String?
    var shape: NodeShape?
    var classes: [String]

    /// Read `text`. The id is empty when the text has none.
    ///
    /// - Throws: `MermaidError.internalFailure` for a label such as `[/]`, on
    ///   which the Rust renderer fails as well.
    init(_ text: ScalarText) throws {
        let (base, classes) = Self.splitClasses(text)
        self.classes = classes
        if let parts = try Self.flagLabel(base) ?? Self.bracketedLabel(base) {
            (id, label, shape) = (parts.id.string, parts.label, parts.shape)
        } else {
            id = base.words().first?.string ?? ""
        }
    }

    typealias LabelParts = (id: ScalarText, label: String, shape: NodeShape)

    /// Separate the classes of `id:::first:::second` from what they apply to.
    static func splitClasses(_ text: ScalarText) -> (base: ScalarText, classes: [String]) {
        guard let (base, after) = text.splitOnce(":::") else { return (text.trimmed(), []) }
        var classes: [String] = []
        var rest = after
        while let (name, following) = rest.splitOnce(":::") {
            classes.append(name.trimmed().string)
            rest = following
        }
        classes.append(rest.trimmed().string)
        return (base.trimmed(), classes.filter { !$0.isEmpty })
    }

    /// Read `id>label]`, the flag shape.
    private static func flagLabel(_ text: ScalarText) -> LabelParts? {
        guard !text.contains("["), let bracket = text.firstIndex(of: ">"),
              let label = text[(bracket + 1)...].dropping(suffix: "]")?.trimmed()
        else { return nil }
        let id = text[..<bracket].trimmed()
        guard !id.isEmpty, !label.isEmpty else { return nil }
        return (id, removingQuotes(from: label), .asymmetric)
    }

    /// Read `id[label]`, `id(label)` or `id{label}`, and the shapes written with
    /// further marks inside the brackets.
    static func bracketedLabel(_ text: ScalarText) throws -> LabelParts? {
        for bracket in Bracket.all {
            guard let start = text.firstIndex(of: bracket.open), text.last == bracket.close else {
                continue
            }
            let id = text[..<start].trimmed()
            guard !id.isEmpty else { continue }
            let (label, shape) = try bracket.label(text[start...])
            return (id, label, shape)
        }
        return nil
    }

    /// `text` trimmed, and without the pair of quotes around it.
    static func removingQuotes(from text: ScalarText) -> String {
        let trimmed = text.trimmed()
        for quote in ["\"", "'"] {
            if let inside = trimmed.dropping(prefix: quote)?.dropping(suffix: quote) {
                return inside.string
            }
        }
        return trimmed.string
    }
}

/// A pair of brackets, and the shapes that start with it.
private struct Bracket {
    var open: Unicode.Scalar
    var close: Unicode.Scalar
    /// The marks around the label of each shape, in the order they are tried.
    var shapes: [(prefix: String, suffix: String, shape: NodeShape)]

    static let all = [
        Bracket(open: "[", close: "]", shapes: [
            ("[/", "/]", .parallelogram),
            ("[\\", "\\]", .parallelogramAlt),
            ("[/", "\\]", .trapezoid),
            ("[\\", "/]", .trapezoidAlt),
            ("[[", "]]", .subroutine),
            ("[(", ")]", .cylinder),
            ("[", "]", .rectangle),
        ]),
        Bracket(open: "(", close: ")", shapes: [
            ("(((", ")))", .doubleCircle),
            ("((", "))", .doubleCircle),
            ("([", "])", .stadium),
            ("(", ")", .roundRect),
        ]),
        Bracket(open: "{", close: "}", shapes: [
            ("{{", "}}", .hexagon),
            ("{", "}", .diamond),
        ]),
    ]

    /// Read `text`, which starts and ends with the brackets.
    func label(_ text: ScalarText) throws -> (label: String, shape: NodeShape) {
        for (prefix, suffix, shape) in shapes where text.hasPrefix(prefix) && text.hasSuffix(suffix) {
            guard let label = text.dropping(prefix: prefix)?.dropping(suffix: suffix) else {
                // The marks overlap, as in `[/]`.
                throw MermaidError.internalFailure(reason: "node label too short: \(text.string)")
            }
            return (NodeToken.removingQuotes(from: label), shape)
        }
        return (text.string, .rectangle)
    }
}
