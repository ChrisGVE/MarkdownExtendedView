// ClassParser.swift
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
/// Parses class diagrams.
///
/// The parser reads one line at a time. Lines that make no sense are ignored.
struct ClassParser {
    /// What the source says about one class.
    private struct Entry {
        var isNode = false
        var label: String?
        var stereotypes: [String] = []
        var members: [ScalarText] = []
    }

    private var graph = Graph()
    private var classes = NamedEntries<Entry>()
    /// The classes to draw, in source order. Members alone do not make a class.
    private var nodes: [Int] = []
    /// The class whose `{` has no `}` yet.
    private var openClass: Int?

    /// Parse `source`.
    ///
    /// No statement stands for more elements than it names, so the size limit of a
    /// source bounds the graph as well.
    ///
    /// - Throws: `MermaidSyntaxError` for a broken directive; `CancellationError`.
    static func parse(_ source: ScalarText) throws -> ParsedDiagram {
        let preprocessed = try Preprocessor.trimmedLines(of: source)
        var parser = ClassParser()
        parser.graph.kind = .class
        for line in preprocessed.lines {
            try Task.checkCancellation()
            parser.read(line)
        }
        parser.finish()
        return ParsedDiagram(graph: parser.graph, settings: preprocessed.settings)
    }

    private init() {}

    private mutating func read(_ line: ScalarText) {
        if line.hasPrefixIgnoringASCIICase("classdiagram") {
            let words = line.words()
            if words.count > 1, let direction = Direction(token: words[1].string) {
                graph.direction = direction
            }
        } else if let direction = Direction(statement: line) {
            graph.direction = direction
        } else if let openClass {
            readBody(line, of: openClass)
        } else if let relation = ClassRelation(line) {
            add(relation)
        } else if let declaration = ClassDeclaration(line) {
            add(declaration)
        } else if let (id, member) = Self.member(in: line) {
            addMember(member, to: number(of: id.string))
        }
    }

    // MARK: Classes

    private mutating func number(of id: String) -> Int {
        classes.number(of: id, newEntry: Entry())
    }

    /// Draw the class `id`, which gets `label` if there is one.
    private mutating func addNode(_ id: String, label: String?) -> Int {
        let number = number(of: id)
        if let label { classes[number].label = label }
        if !classes[number].isNode {
            classes[number].isNode = true
            nodes.append(number)
        }
        return number
    }

    private mutating func add(_ declaration: ClassDeclaration) {
        let number = addNode(declaration.id, label: declaration.label)
        for entry in declaration.body.pieces(separatedBy: { $0 == ";" }) {
            let member = entry.trimmed()
            if !member.isEmpty { addMember(member, to: number) }
        }
        if declaration.isOpen { openClass = number }
    }

    private mutating func readBody(_ line: ScalarText, of number: Int) {
        guard let brace = line.firstIndex(of: "}") else { return addMember(line, to: number) }
        let member = line[..<brace].trimmed()
        if !member.isEmpty { addMember(member, to: number) }
        openClass = nil
    }

    /// Read `Class : member`.
    private static func member(in line: ScalarText) -> (id: ScalarText, member: ScalarText)? {
        guard let (before, after) = line.splitOnce(":") else { return nil }
        let id = before.trimmed()
        let member = after.trimmed()
        guard !id.isEmpty, !member.isEmpty, !id.contains(" ") else { return nil }
        return (id, member)
    }

    private mutating func addMember(_ member: ScalarText, to number: Int) {
        let isStereotype = member.count > 4 && member.hasPrefix("<<") && member.hasSuffix(">>")
        if isStereotype {
            classes[number].stereotypes.append(member.string)
        } else {
            classes[number].members.append(member)
        }
    }

    // MARK: Relations

    private mutating func add(_ relation: ClassRelation) {
        let left = Self.end(relation.left)
        let right = Self.end(relation.right)
        let from = addNode(left.id, label: left.label)
        let to = addNode(right.id, label: right.label)
        graph.edges.append(relation.edge(from: classes.names[from], to: classes.names[to]))
    }

    /// The class at the end of a relation. A name in quotes is a label as well.
    private static func end(_ text: ScalarText) -> (id: String, label: String?) {
        guard text.first == "\"", text.last == "\"" else { return (text.string, nil) }
        let label = NodeToken.removingQuotes(from: text)
        return (label, label)
    }

    // MARK: Labels

    private mutating func finish() {
        graph.addNodes(nodes.map { number in
            let id = classes.names[number]
            let label = Self.label(of: classes[number], id: id)
            return Node(id: id, label: label, shape: .rectangle)
        })
    }

    /// The lines of the box: stereotypes, name, attributes and methods, with `---`
    /// before each of the last two parts.
    private static func label(of entry: Entry, id: String) -> String {
        var lines = entry.stereotypes
        lines.append(entry.label ?? id)
        let isMethod = { (member: ScalarText) in member.contains("(") && member.contains(")") }
        let attributes = entry.members.filter { !isMethod($0) }
        let methods = entry.members.filter(isMethod)
        if !attributes.isEmpty { lines += ["---"] + attributes.map(\.string) }
        if !methods.isEmpty { lines += ["---"] + methods.map(signature) }
        return lines.joined(separator: "\n")
    }

    /// `method`, with ` : ` between the parentheses and the type after them.
    private static func signature(_ method: ScalarText) -> String {
        guard let close = method.firstIndex(of: ")") else { return method.string }
        let parameters = method[...close].string
        let type = method[(close + 1)...].trimmed()
        if type.isEmpty { return method.string }
        if type.first == ":" { return "\(parameters) \(type.string)" }
        let hasType = method.firstRange(of: "):") != nil || method.firstRange(of: ") :") != nil
        return hasType ? method.string : "\(parameters) : \(type.string)"
    }
}
