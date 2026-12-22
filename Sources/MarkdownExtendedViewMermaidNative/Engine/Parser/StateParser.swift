// StateParser.swift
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
/// Parses state diagrams.
///
/// The parser reads one statement at a time and adds what it finds to the graph.
/// Statements that make no sense are ignored.
struct StateParser: StylingParser {
    /// Most composite state members, class assignments and scalars read again that
    /// a state diagram may have, taken together.
    ///
    /// A state is a member of every composite state around it, and `class A,B x,y`
    /// stands for four assignments. A composite state written on one line, as in
    /// `state A { state B { x --> y } }`, is read again for each level. The limit
    /// is the one for flowcharts, for the same reason.
    static let maxExpansion = FlowchartParser.maxExpansion

    /// What the source says about one name.
    struct Entry {
        /// The label given with `state "title" as name`.
        var title: String?
        var descriptions: [String] = []
        var classes: [String] = []
        /// `nil` as long as only a composite state or a style has the name.
        var state: State?
        var outgoingCount = 0
        var incomingCount = 0
    }

    /// A state to draw.
    ///
    /// The label is only made at the end. A state with many descriptions would
    /// otherwise get a longer label for each, all but the last in vain.
    struct State {
        var shape: NodeShape = .rectangle
        /// The first line of the label; `nil` stands for the name.
        var title: String?
        /// How many of the descriptions the label shows.
        var descriptionCount = 0
    }

    /// The `[*]` states in all composite states of one name.
    private struct Scope {
        var start: Int?
        var end: Int?
    }

    /// A composite state whose `}` has not come yet.
    private struct OpenComposite {
        /// Index into `graph.subgraphs`.
        var subgraph: Int
        var scope: Int
        var members: Set<Int> = []
        /// Where each region starts in the members of the subgraph.
        var regionStarts = [0]
    }

    var graph = Graph()
    private var names = NamedEntries<Entry>()
    /// The states to draw, in source order.
    private var states: [Int] = []
    private var scopes = NamedEntries<Scope>()
    /// The open composite states, outermost first.
    private var openComposites: [OpenComposite] = []
    private var regionCount = 0
    private var expansion = 0

    /// The scope of the states outside any composite state, and of those inside one
    /// without a name.
    private static let rootScope = "root"

    /// Parse `source`.
    ///
    /// - Throws: `MermaidSyntaxError` for a broken directive; `MermaidError.tooLarge`
    ///   above `maxExpansion`; `CancellationError`.
    static func parse(_ source: ScalarText) throws -> ParsedDiagram {
        let preprocessed = try Preprocessor.trimmedLines(of: source)
        var parser = StateParser()
        parser.graph.kind = .state
        for line in preprocessed.lines { try parser.read(line: line) }
        parser.finish()
        return ParsedDiagram(graph: parser.graph, settings: preprocessed.settings)
    }

    private init() {}

    // MARK: Statements

    /// Read a line, and then what stands after the `{` of its composite states. The
    /// statements after a composite state come before its content.
    private mutating func read(line: ScalarText) throws {
        var pending = [line]
        while let text = pending.popLast() {
            try Task.checkCancellation()
            for statement in Preprocessor.statements(in: text) {
                guard let content = try read(statement), !content.isEmpty else { continue }
                try expand(by: content.count)
                guard let (inside, after) = content.splitOnce("}") else {
                    pending.append(content)
                    continue
                }
                // The last one appended is read first.
                pending.append(after.trimmed())
                pending.append(["}"])
                pending.append(inside.trimmed())
            }
        }
    }

    /// Read one statement.
    ///
    /// - Returns: what stands after the `{` when the statement opens a composite state.
    private mutating func read(_ statement: ScalarText) throws -> ScalarText? {
        let (line, mark) = StateStatement.removingStereotype(statement)
        if line.hasPrefixIgnoringASCIICase("statediagram") { return nil }
        if let direction = Direction(statement: line) {
            graph.direction = direction
        } else if try readSharedStyling(line) {
            return nil
        } else if line.equals("}") {
            try closeComposite()
        } else if line.equals("--") {
            startRegion()
        } else if let header = StateStatement.composite(line) {
            openComposite(header)
            return header.content
        } else if let named = StateStatement.titled(line) {
            let number = number(of: named.id)
            names[number].title = mark == .bar ? "" : named.text
            try addState(number, shape: mark?.shape ?? .roundRect, classes: named.classes)
        } else if let transition = StateTransition(line) {
            try add(transition)
        } else if let named = StateStatement.described(line) {
            let number = number(of: named.id)
            names[number].descriptions.append(mark == .bar ? "" : named.text)
            try addState(number, shape: mark?.shape ?? .roundRect, classes: named.classes)
        } else if let note = StateStatement.note(line) {
            try add(note)
        } else if let (id, classes) = StateStatement.plain(line) {
            let number = number(of: id)
            if mark == .bar { names[number].title = "" }
            try addState(number, shape: mark?.shape ?? .roundRect, classes: classes)
        }
        return nil
    }

    /// Count `count` more elements towards `maxExpansion`.
    mutating func expand(by count: Int) throws {
        expansion += count
        guard expansion <= Self.maxExpansion else { throw MermaidError.tooLarge }
    }

    // MARK: States

    private mutating func number(of name: String) -> Int {
        names.number(of: name, newEntry: Entry())
    }

    /// Add `classes` to those of the state or composite state `name`.
    mutating func addClasses(_ classes: [String], to name: String) {
        let number = number(of: name)
        names[number].classes.append(contentsOf: classes)
    }

    /// Add the state `number`, its classes and its membership in the composite states
    /// around it.
    private mutating func addState(_ number: Int, shape: NodeShape?, classes: [String]) throws {
        updateState(number, shape: shape)
        names[number].classes.append(contentsOf: classes)
        try addToComposites(number)
    }

    /// Add the state `number` if it is new, then update its label and, if there is
    /// one, its shape. A state without title and descriptions keeps its label.
    private mutating func updateState(_ number: Int, shape: NodeShape?) {
        if names[number].state == nil {
            names[number].state = State()
            states.append(number)
        }
        if let shape { names[number].state?.shape = shape }
        let title = names[number].title
        let descriptionCount = names[number].descriptions.count
        if title != nil || descriptionCount > 0 {
            names[number].state?.title = title
            names[number].state?.descriptionCount = descriptionCount
        }
    }

    // MARK: Transitions

    private mutating func add(_ transition: StateTransition) throws {
        let left = NodeToken.splitClasses(transition.left)
        let right = NodeToken.splitClasses(transition.right)
        let source = end(left.base, isStart: true)
        let target = end(right.base, isStart: false)
        // Both shapes are found before either state is added.
        for (end, shape) in [(source, shape(of: source)), (target, shape(of: target))] {
            updateState(end.number, shape: shape)
            if end.isPseudoState {
                names[end.number].state?.title = ""
                names[end.number].state?.descriptionCount = 0
            }
        }
        names[source.number].classes.append(contentsOf: left.classes)
        names[target.number].classes.append(contentsOf: right.classes)
        try addToComposites(source.number)
        try addToComposites(target.number)
        names[source.number].outgoingCount += 1
        names[target.number].incomingCount += 1
        graph.edges.append(transition.edge(
            from: names.names[source.number], to: names.names[target.number]
        ))
    }

    /// One end of a transition. A pseudostate is a `[*]`.
    private typealias End = (number: Int, isPseudoState: Bool, isStart: Bool)

    private mutating func end(_ text: ScalarText, isStart: Bool) -> End {
        guard text.equals("[*]") || text.equals("*") else {
            return (number(of: NodeToken.removingQuotes(from: text)), false, isStart)
        }
        let scope = openComposites.last?.scope
            ?? scopes.number(of: Self.rootScope, newEntry: Scope())
        if let number = isStart ? scopes[scope].start : scopes[scope].end {
            return (number, true, isStart)
        }
        let number = number(of: "__\(isStart ? "start" : "end")_\(scopes.names[scope])__")
        if isStart { scopes[scope].start = number } else { scopes[scope].end = number }
        return (number, true, isStart)
    }

    /// The shape that a transition gives to its end, if any.
    private func shape(of end: End) -> NodeShape? {
        if end.isPseudoState { return end.isStart ? .circle : .doubleCircle }
        return names[end.number].state == nil ? .roundRect : nil
    }

    // MARK: Notes

    private mutating func add(_ note: StateNote) throws {
        let (id, classes) = StateStatement.name(ScalarText(note.target))
        if id.isEmpty { return }
        let number = number(of: id)
        let isNew = names[number].state == nil
        try addState(number, shape: isNew ? .roundRect : nil, classes: classes)
        graph.stateNotes.append(
            StateNote(position: note.position, target: names.names[number], label: note.label)
        )
    }

    // MARK: Composite states

    private mutating func openComposite(_ header: StateStatement.Composite) {
        if let id = header.id {
            let number = number(of: id)
            names[number].title = header.label
        }
        graph.subgraphs.append(
            Subgraph(id: header.id, label: header.label, nodes: [], direction: nil, icon: nil)
        )
        openComposites.append(OpenComposite(
            subgraph: graph.subgraphs.count - 1,
            scope: scopes.number(of: header.id ?? Self.rootScope, newEntry: Scope())
        ))
    }

    private mutating func addToComposites(_ number: Int) throws {
        // Whatever is in a composite state is in all those around it as well, so the
        // first one that has the state, from the inside out, ends the search.
        for index in openComposites.indices.reversed() {
            guard openComposites[index].members.insert(number).inserted else { break }
            try expand(by: 1)
            graph.subgraphs[openComposites[index].subgraph].nodes.append(names.names[number])
        }
    }

    private mutating func startRegion() {
        guard let innermost = openComposites.indices.last else { return }
        let subgraph = openComposites[innermost].subgraph
        openComposites[innermost].regionStarts.append(graph.subgraphs[subgraph].nodes.count)
    }

    /// Close the innermost composite state. If `--` divides it into two or more
    /// regions with states, each region becomes an invisible subgraph.
    private mutating func closeComposite() throws {
        guard let composite = openComposites.popLast() else { return }
        let members = graph.subgraphs[composite.subgraph].nodes
        let ends = composite.regionStarts.dropFirst() + [members.count]
        let regions = zip(composite.regionStarts, ends).filter { $0 < $1 }
        guard regions.count > 1 else { return }
        try expand(by: members.count)
        for (start, end) in regions {
            let id = "__region_\(regionCount)__"
            regionCount += 1
            graph.subgraphs.append(Subgraph(
                id: id, label: "", nodes: Array(members[start..<end]), direction: nil, icon: nil
            ))
            graph.subgraphStyles[id] = NodeStyle(fill: "none", stroke: "none", strokeWidth: 0)
        }
    }

    // MARK: Result

    private mutating func finish() {
        for scope in scopes.indices where scopes.names[scope] != Self.rootScope {
            // Several transitions at the `[*]` of a composite state fork or join there.
            if let start = scopes[scope].start, names[start].outgoingCount > 1 { makeBar(start) }
            if let end = scopes[scope].end, names[end].incomingCount > 1 { makeBar(end) }
        }
        for number in names.indices where !names[number].classes.isEmpty {
            graph.nodeClasses[names.names[number]] = names[number].classes
        }
        graph.addNodes(states.compactMap { number in
            let id = names.names[number]
            guard let state = names[number].state else { return nil }
            var lines = [state.title ?? id]
            if state.descriptionCount > 0 {
                lines += ["---"] + names[number].descriptions.prefix(state.descriptionCount)
            }
            return Node(id: id, label: lines.joined(separator: "\n"), shape: state.shape)
        })
    }

    private mutating func makeBar(_ number: Int) {
        names[number].state = State(shape: .forkJoin, title: "")
    }
}
