// StateParser+Statements.swift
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
/// Reads the statements of a state diagram, one function for each kind.
///
/// A function returns `nil` when the statement is not of its kind.
enum StateStatement {
    /// What a `<<stereotype>>` makes of a state.
    enum Stereotype {
        case choice
        /// A fork or a join, which has no label.
        case bar

        var shape: NodeShape {
            switch self {
            case .choice: return .diamond
            case .bar: return .forkJoin
            }
        }
    }

    /// A state with a title or a description.
    typealias NamedText = (id: String, text: String, classes: [String])

    /// The start of a composite state.
    struct Composite {
        /// `nil` in `state "label" {`.
        var id: String?
        var label: String
        /// What stands after the `{`.
        var content: ScalarText
    }

    /// Take the first `<<stereotype>>` out of a statement that starts with `state`.
    /// An unknown one is dropped.
    static func removingStereotype(_ text: ScalarText) -> (rest: ScalarText, mark: Stereotype?) {
        guard text.hasPrefix("state "), let (before, opened) = text.splitOnce("<<"),
              let (name, after) = opened.splitOnce(">>")
        else { return (text, nil) }
        let kept = [before.trimmedEnd(), after.trimmedStart()].filter { !$0.isEmpty }
        let rest = ScalarText(kept.joined(separator: [" "]))
        switch name.trimmed().asciiLowercased().string {
        case "choice": return (rest, .choice)
        case "fork", "join": return (rest, .bar)
        default: return (rest, nil)
        }
    }

    /// Read a name with classes, such as `Idle:::hot`.
    static func name(_ text: ScalarText) -> (id: String, classes: [String]) {
        let (base, classes) = NodeToken.splitClasses(text)
        return (NodeToken.removingQuotes(from: base), classes)
    }

    /// Read `state Name {`, `state "label" as Name {`, `state Name as label {` or
    /// `state "label" {`.
    static func composite(_ line: ScalarText) -> Composite? {
        guard line.hasPrefix("state "), let (before, after) = line.splitOnce("{") else { return nil }
        let head = argument(before.trimmed())
        let content = after.trimmed()
        if head.isEmpty { return nil }

        if head.first == "\"" {
            guard let (label, rest) = head.dropFirst().splitOnce("\"") else { return nil }
            let alias = rest.trimmed()
            guard alias.hasPrefixIgnoringASCIICase("as ") else {
                return Composite(id: nil, label: label.string, content: content)
            }
            // The line was trimmed at the end, so there is a name.
            return Composite(id: alias.dropFirst(3).trimmed().string, label: label.string, content: content)
        }
        if let (id, label) = head.splitAtAs() {
            // Neither side is empty: the head was trimmed.
            return Composite(
                id: NodeToken.removingQuotes(from: id),
                label: NodeToken.removingQuotes(from: label), content: content
            )
        }
        let id = NodeToken.removingQuotes(from: head)
        return Composite(id: id, label: id, content: content)
    }

    /// Read `state "title" as Name`.
    static func titled(_ line: ScalarText) -> NamedText? {
        guard line.hasPrefix("state "), !line.contains("{"),
              let (title, rest) = argument(line).dropping(prefix: "\"")?.splitOnce("\"")
        else { return nil }
        let alias = rest.trimmed()
        guard alias.hasPrefixIgnoringASCIICase("as ") else { return nil }
        let (id, classes) = name(alias.dropFirst(3))
        return id.isEmpty ? nil : (id, title.string, classes)
    }

    /// Read `Name : description`, with or without `state` before it.
    static func described(_ line: ScalarText) -> NamedText? {
        if line.hasPrefixIgnoringASCIICase("note ") { return nil }
        let text = line.dropping(prefix: "state ")?.trimmed() ?? line
        guard text.splitAtAs() == nil, let colon = descriptionColon(in: text) else { return nil }
        let (id, classes) = name(text[..<colon])
        let description = NodeToken.removingQuotes(from: text[(colon + 1)...])
        return id.isEmpty || description.isEmpty ? nil : (id, description, classes)
    }

    /// The first colon that does not start a `:::`.
    private static func descriptionColon(in text: ScalarText) -> Int? {
        var rest = text
        while let colon = rest.firstIndex(of: ":") {
            guard rest[colon...].hasPrefix(":::") else { return colon }
            rest = rest[(colon + 3)...]
        }
        return nil
    }

    /// Read `note right of Name : text`. The target may have classes.
    static func note(_ line: ScalarText) -> StateNote? {
        guard line.hasPrefixIgnoringASCIICase("note ") else { return nil }
        let text = line.dropFirst(4).trimmed()
        let place: (position: StateNotePosition, text: ScalarText)
        if text.hasPrefixIgnoringASCIICase("right of ") {
            place = (.rightOf, text.dropFirst(9))
        } else if text.hasPrefixIgnoringASCIICase("left of ") {
            place = (.leftOf, text.dropFirst(8))
        } else {
            return nil
        }
        let (target, label) = place.text.splitLabel()
        guard let label, !target.isEmpty else { return nil }
        return StateNote(position: place.position, target: target.string, label: label)
    }

    /// Read `state Name`.
    static func plain(_ line: ScalarText) -> (id: String, classes: [String])? {
        guard line.hasPrefix("state "), !line.contains("{") else { return nil }
        let text = argument(line)
        if text.splitAtAs() != nil { return nil }
        let (id, classes) = name(text)
        return id.isEmpty ? nil : (id, classes)
    }

    /// What follows the keyword `state`, however often that is repeated.
    private static func argument(_ line: ScalarText) -> ScalarText {
        line.droppingAll(prefix: "state ").trimmed()
    }
}

/// A statement such as `Idle --> Active : start`.
struct StateTransition {
    var left: ScalarText
    var right: ScalarText
    private var label: String?
    private var arrow: String

    /// The arrows, in the order they are looked for. An arrow that contains another
    /// one comes first.
    private static let arrows = ["<-->", "<--", "-->", "<->", "->", "<-", "..>", "<.."]

    /// Read `text`. `nil` when it has no arrow with something on both sides.
    init?(_ text: ScalarText) {
        for arrow in Self.arrows {
            guard let (before, after) = text.splitOnce(arrow) else { continue }
            let left = before.trimmed()
            if left.isEmpty || after.trimmed().isEmpty { continue }
            self.left = left
            (right, label) = after.splitLabel()
            self.arrow = arrow
            return
        }
        return nil
    }

    func edge(from: String, to: String) -> Edge {
        Edge(
            from: from, to: to, label: label, directed: true,
            arrowStart: arrow.hasPrefix("<"), arrowEnd: arrow.hasSuffix(">"),
            style: arrow.contains("..") ? .dotted : .solid
        )
    }
}
