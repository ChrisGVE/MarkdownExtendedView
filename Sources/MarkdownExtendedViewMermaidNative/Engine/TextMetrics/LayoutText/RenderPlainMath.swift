// RenderPlainMath.swift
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

/// Turns the few LaTeX constructs that diagrams use into one line of plain text,
/// for example `x^2` into `x²` and `\frac{1}{2}` into `(1)/(2)`.
///
/// The Rust renderer calls itself for each group in braces. Here the enclosing text
/// waits in `enclosing` instead, so that a label with deeply nested groups cannot
/// exhaust the stack of the thread.
///
/// Each level is copied into the one around it, and a script is rendered twice, so the
/// time grows with the length of the text times the depth of its groups. The depth is
/// limited, and rendering stops when the task is cancelled.
struct PlainMathRenderer {

    /// A stretch of the input being rendered, and what it has given so far.
    private struct Level {
        var index: Int
        let end: Int
        var output = ScalarText()
        /// What to do with the group that is being rendered one level down.
        var pending: GroupUse?
    }

    /// The construct that a group in braces belongs to.
    private enum GroupUse {
        case root
        case numerator
        case denominator(numerator: ScalarText)
        /// `\text` and `\overbrace`: only the content counts.
        case content
        case environmentStart
        case environmentEnd
        case script(superscript: Bool)
    }

    /// Groups nested deeper than this are read as if their braces were not there. The
    /// Rust renderer has no limit and ends the process at some thousand levels.
    static let maxDepth = 400

    private let input: ScalarText
    /// The position of the closing brace for each opening one that has a partner.
    private let closingBraces: [Int: Int]
    private var level: Level
    private var enclosing: [Level] = []

    private init(_ input: ScalarText) {
        self.input = input
        closingBraces = Self.closingBraces(in: input)
        level = Level(index: input.startIndex, end: input.endIndex)
    }

    /// The plain text for `input`.
    ///
    /// Stops early when the task is cancelled. The text is incomplete then, and the
    /// caller has to give up.
    static func render(_ input: ScalarText) -> ScalarText {
        var renderer = PlainMathRenderer(input)
        return renderer.run()
    }

    private mutating func run() -> ScalarText {
        while true {
            if level.index < level.end {
                renderNext()
                continue
            }
            if Task.isCancelled { return level.output }
            let rendered = Self.joiningWords(of: level.output)
            guard let outer = enclosing.popLast() else { return rendered }
            level = outer
            if let use = level.pending {
                level.pending = nil
                finish(use, with: rendered)
            }
        }
    }

    /// `text` with one space for each run of white space, and none at the ends.
    ///
    /// The text of a nested group passes here once for each level around it, and all
    /// but the first time there is nothing to do.
    private static func joiningWords(of text: ScalarText) -> ScalarText {
        var followsSpace = true
        for scalar in text {
            let isSpace = scalar.isSpace
            if isSpace, followsSpace || scalar != " " {
                return ScalarText(text.words().joined(separator: [" "]))
            }
            followsSpace = isSpace
        }
        return followsSpace ? text.trimmedEnd() : text
    }

    /// Whether `scalar` is more than itself in math.
    private static func isSpecial(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "\\", "^", "_", "{", "}", "&": return true
        default: return false
        }
    }

    /// The scalar `offset` places ahead, or `nil` past the end of the level.
    private func peek(_ offset: Int = 0) -> Unicode.Scalar? {
        let position = level.index + offset
        return position < level.end ? input[position] : nil
    }

    private mutating func renderNext() {
        guard let scalar = peek() else { return }
        switch scalar {
        case "\\":
            renderCommand()
        case "^", "_":
            renderScript(superscript: scalar == "^")
        case "{", "}":
            level.index += 1
        case "&":
            level.output.append(" ")
            level.index += 1
        default:
            let rest = input[level.index..<level.end]
            let next = rest.firstIndex(where: Self.isSpecial) ?? level.end
            level.output += input[level.index..<next]
            level.index = next
        }
    }
}

// MARK: - Commands

extension PlainMathRenderer {

    /// Commands replaced by one letter.
    private static let letters: [String: Unicode.Scalar] = [
        "pi": "π", "alpha": "α", "beta": "β", "gamma": "γ", "delta": "δ",
        "lambda": "λ", "mu": "μ", "sigma": "σ", "theta": "θ",
    ]

    private mutating func renderCommand() {
        if peek(1) == "\\" {
            level.output += [";", " "]
            level.index += 2
            return
        }
        level.index += 1
        let name = readCommandName()
        switch name {
        case "sqrt": readGroup(for: .root)
        case "frac": readGroup(for: .numerator)
        case "text", "overbrace": readGroup(for: .content)
        case "begin": readGroup(for: .environmentStart)
        case "end": readGroup(for: .environmentEnd)
        case "left", "right", "cdot": break
        case "": level.output.append("\\")
        default:
            if let letter = Self.letters[name] {
                level.output.append(letter)
            } else {
                level.output += name.unicodeScalars
            }
        }
    }

    private mutating func readCommandName() -> String {
        var name = ""
        while let scalar = peek(), scalar.isASCII, scalar.properties.isAlphabetic {
            name.unicodeScalars.append(scalar)
            level.index += 1
        }
        return name
    }
}

// MARK: - Groups

extension PlainMathRenderer {

    /// Starts on the group in braces that comes next, white space before it aside.
    /// Without a complete group, `use` goes on at once with none.
    private mutating func readGroup(for use: GroupUse) {
        while peek()?.properties.isWhitespace == true {
            level.index += 1
        }
        guard let close = matchingBrace() else {
            finish(use, with: nil)
            return
        }
        let group = Level(index: level.index + 1, end: close)
        level.index = close + 1
        level.pending = use
        enclosing.append(level)
        level = group
    }

    /// The position of the brace that closes the one at the current position.
    private func matchingBrace() -> Int? {
        guard enclosing.count < Self.maxDepth,
              let close = closingBraces[level.index],
              close < level.end
        else { return nil }
        return close
    }

    private static func closingBraces(in input: ScalarText) -> [Int: Int] {
        var closing: [Int: Int] = [:]
        var open: [Int] = []
        for position in input.indices {
            if input[position] == "{" {
                open.append(position)
            } else if input[position] == "}", let start = open.popLast() {
                closing[start] = position
            }
        }
        return closing
    }

    private mutating func finish(_ use: GroupUse, with group: ScalarText?) {
        switch use {
        case .root:
            if let group {
                level.output += ["√", "("] + group + [")"]
            }
        case .numerator:
            readGroup(for: .denominator(numerator: group ?? []))
        case .denominator(let numerator):
            level.output += ["("] + numerator + [")", "/", "("] + (group ?? []) + [")"]
        case .content:
            level.output += group ?? []
        case .environmentStart:
            appendBracket("[", ifMatrix: group)
        case .environmentEnd:
            appendBracket("]", ifMatrix: group)
        case .script(let superscript):
            appendScript(group ?? [], superscript: superscript)
        }
    }

    private mutating func appendBracket(_ bracket: Unicode.Scalar, ifMatrix name: ScalarText?) {
        if name?.firstRange(of: "matrix") != nil {
            level.output.append(bracket)
        }
    }
}

// MARK: - Superscripts and subscripts

extension PlainMathRenderer {

    private static let superscripts = scriptTable("⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾")
    private static let subscripts = scriptTable("₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎")

    private static func scriptTable(_ scripts: String) -> [Unicode.Scalar: Unicode.Scalar] {
        Dictionary(
            uniqueKeysWithValues: zip("0123456789+-=()".unicodeScalars, scripts.unicodeScalars)
        )
    }

    private mutating func renderScript(superscript: Bool) {
        level.index += 1
        if peek() == "{" {
            readGroup(for: .script(superscript: superscript))
        } else if let scalar = peek() {
            level.index += 1
            appendScript([scalar], superscript: superscript)
        } else {
            appendScript([], superscript: superscript)
        }
    }

    /// Appends `value` in small characters when all of it has them, and otherwise in
    /// parentheses after `^` or `_`.
    private mutating func appendScript(_ value: ScalarText, superscript: Bool) {
        let table = superscript ? Self.superscripts : Self.subscripts
        if !value.isEmpty, value.allSatisfy({ table[$0] != nil }) {
            level.output += value.compactMap { table[$0] }
            return
        }
        // Renders a group a second time, as the Rust renderer does. That cannot nest
        // further: the first pass left no braces, and other scripts are one scalar. It
        // changes the text, because the first pass writes `^(`, which reads as a script.
        level.output += [superscript ? "^" : "_", "("]
        level.output += Self.render(value)
        level.output.append(")")
    }
}
