// SequenceStatement.swift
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
/// Reads the single statements of a sequence diagram.
///
/// Every function takes a trimmed line and returns `nil` when the line is another
/// statement. Keywords are recognised in any ASCII case.
enum SequenceStatement {
    /// `participant A as Alice`.
    struct Declaration {
        var id: String
        var label: String?
        var shape: NodeShape
    }

    /// `else otherwise`, the start of a further branch of a frame.
    struct Section {
        /// The only kind of frame that has such branches; `nil` for any.
        var frameKind: SequenceFrameKind?
        var label: String?
    }

    /// `activate A`.
    struct Activation {
        var id: String
        var kind: SequenceActivationKind
    }

    /// `A->>+B: text`.
    struct Message {
        var from: String
        var to: String
        var label: String?
        var style: EdgeStyle
        /// What the message does to the activation bar of `to`.
        var activation: SequenceActivationKind?
    }

    /// The text after `keyword`, which is lower-case and may end with a space.
    private static func dropping(keyword: String, from line: ScalarText) -> ScalarText? {
        line.hasPrefixIgnoringASCIICase(keyword) ? line.dropFirst(keyword.utf8.count) : nil
    }

    /// The label after `keyword`; `nil` as a whole when `line` is not the keyword
    /// alone or followed by a space.
    private static func label(after keyword: String, in line: ScalarText) -> (text: String?, Void)? {
        guard let rest = dropping(keyword: keyword, from: line), rest.isEmpty || rest.first == " "
        else { return nil }
        let label = rest.trimmed()
        return (label.isEmpty ? nil : NodeToken.removingQuotes(from: label), ())
    }

    // MARK: Participants

    private static let declarationKeywords: [(keyword: String, shape: NodeShape)] = [
        ("participant ", .actorBox), ("actor ", .actorBox), ("boundary ", .actorBox),
        ("control ", .actorBox), ("entity ", .actorBox), ("database ", .cylinder),
    ]

    static func declaration(_ line: ScalarText) -> Declaration? {
        for (keyword, shape) in declarationKeywords {
            guard let rest = dropping(keyword: keyword, from: line)?.trimmed(), !rest.isEmpty else {
                continue
            }
            if let (id, label) = rest.splitAtAs() {
                return Declaration(
                    id: NodeToken.removingQuotes(from: id),
                    label: NodeToken.removingQuotes(from: label), shape: shape
                )
            }
            let id = NodeToken.removingQuotes(from: rest)
            // A name in double quotes is a label as well.
            let isLabel = rest.first == "\"" && rest.last == "\""
            return Declaration(id: id, label: isLabel ? id : nil, shape: shape)
        }
        return nil
    }

    // MARK: Boxes

    /// Read `box Aqua Group`. Any line that starts with `box` counts, even when the
    /// word goes on.
    ///
    /// The first of several words is the colour, whatever it is.
    static func box(_ line: ScalarText) -> (label: String?, color: String?)? {
        guard let rest = dropping(keyword: "box", from: line) else { return nil }
        let words = FlowchartParser.quotedWords(in: rest)
        guard let first = words.first else { return (nil, nil) }
        let isTransparent = first.asciiLowercased() == "transparent"
        if words.count == 1 {
            if isTransparent { return (nil, nil) }
            if isColor(first) { return (nil, first) }
        }
        let label = (words.count == 1 ? words[...] : words.dropFirst()).joined(separator: " ")
        let isBlank = label.unicodeScalars.allSatisfy(\.isSpace)
        return (isBlank ? nil : label, words.count == 1 || isTransparent ? nil : first)
    }

    private static func isColor(_ word: String) -> Bool {
        let text = ScalarText(word).trimmed()
        return ["#", "rgb(", "rgba(", "hsl(", "hsla("].contains(where: text.hasPrefixIgnoringASCIICase)
            || text.equalsIgnoringASCIICase("transparent")
    }

    // MARK: Frames

    private static let frameKeywords: [(keyword: String, kind: SequenceFrameKind)] = [
        ("alt", .alt), ("opt", .opt), ("loop", .loop), ("par", .par), ("rect", .rect),
        ("critical", .critical), ("break", .break),
    ]

    /// Read `loop Every minute`, the start of a frame.
    static func frame(_ line: ScalarText) -> (kind: SequenceFrameKind, label: String?)? {
        for (keyword, kind) in frameKeywords {
            if let label = label(after: keyword, in: line) { return (kind, label.text) }
        }
        return nil
    }

    /// Whether `line`, which may have a comment, opens a frame or a box.
    static func opensBlock(_ line: ScalarText) -> Bool {
        let statement = Preprocessor.removingComment(from: line).trimmed()
        return frame(statement) != nil || box(statement) != nil
    }

    static func section(_ line: ScalarText) -> Section? {
        let keywords: [(keyword: String, frameKind: SequenceFrameKind?)] = [
            ("else", nil), ("and", .par), ("option", .critical),
        ]
        for (keyword, frameKind) in keywords {
            if let label = label(after: keyword, in: line) {
                return Section(frameKind: frameKind, label: label.text)
            }
        }
        return nil
    }

    // MARK: Notes

    /// Read `Note over A,B: text`. The index of the note is still to be set.
    static func note(_ line: ScalarText) -> SequenceNote? {
        let positions: [(keyword: String, position: SequenceNotePosition)] = [
            ("left of ", .leftOf), ("right of ", .rightOf), ("over ", .over),
        ]
        guard let rest = dropping(keyword: "note ", from: line)?.trimmed() else { return nil }
        for (keyword, position) in positions {
            guard let place = dropping(keyword: keyword, from: rest) else { continue }
            guard let (targets, after) = place.splitOnce(":") else { return nil }
            let label = after.trimmed()
            let participants = targets.pieces { $0 == "," }
                .map(NodeToken.removingQuotes).filter { !$0.isEmpty }
            guard !label.isEmpty, !participants.isEmpty else { return nil }
            return SequenceNote(
                position: position, participants: participants, label: label.string, index: 0
            )
        }
        return nil
    }

    // MARK: Activations and numbering

    static func activation(_ line: ScalarText) -> Activation? {
        let keywords: [(keyword: String, kind: SequenceActivationKind)] = [
            ("activate ", .activate), ("deactivate ", .deactivate),
        ]
        for (keyword, kind) in keywords {
            if let id = dropping(keyword: keyword, from: line) {
                return Activation(id: NodeToken.removingQuotes(from: id), kind: kind)
            }
        }
        return nil
    }

    /// The number of the first message by an `autonumber` line; `nil` when the line
    /// turns numbering off. What cannot be read counts as 1. A step is ignored.
    static func firstNumber(_ line: ScalarText) -> Int? {
        let words = line.words()
        guard words.count > 1 else { return 1 }
        if ["off", "stop", "disable"].contains(where: words[1].equalsIgnoringASCIICase) { return nil }
        return NumberSyntax.index(words[1]) ?? 1
    }

    // MARK: Messages

    /// The arrows, in the order they are looked for. A `+` or `-` at the end starts
    /// or ends the activation bar of the receiver.
    private static let arrows = [
        "-->>+", "->>+", "-->+", "->+", "-->>-", "->>-", "-->-", "->-", "<--+", "<-+", "<--", "<-",
        "-->>", "->>", "-->", "->",
    ]

    /// Read `A->>B: text`.
    ///
    /// The first arrow of the list that the line has anywhere is the arrow of the
    /// message, so that one in the text can win. For an arrow that points left, the
    /// Rust renderer takes the `-` of `<-` and `<--` for the mark that ends an
    /// activation bar, and draws `<--` solid. The results have to agree, so this
    /// parser does the same.
    static func message(_ line: ScalarText) -> Message? {
        for arrow in arrows {
            guard let (before, after) = line.splitOnce(arrow) else { continue }
            let left = before.trimmed()
            let right = after.trimmed()
            if left.isEmpty || right.isEmpty { continue }
            let (target, label) = right.splitLabel()
            let pointsLeft = arrow.hasPrefix("<")
            return Message(
                from: (pointsLeft ? target : left).string, to: (pointsLeft ? left : target).string,
                label: label, style: arrow.hasPrefix("--") ? .dotted : .solid,
                activation: arrow.hasSuffix("+") ? .activate : arrow.hasSuffix("-") ? .deactivate : nil
            )
        }
        return nil
    }
}
