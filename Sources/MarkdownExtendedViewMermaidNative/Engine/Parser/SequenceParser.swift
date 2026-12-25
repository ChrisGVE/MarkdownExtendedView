// SequenceParser.swift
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
/// Parses sequence diagrams.
///
/// The parser reads one line at a time. A line that makes no sense is ignored. So is
/// a message with an arrow that the parser does not know, such as `-x` or `-)`.
struct SequenceParser {
    /// What the source says about one participant.
    private struct Participant {
        /// The name to display; `nil` stands for the id.
        var label: String?
        var shape: NodeShape = .actorBox
    }

    /// A box around participants whose `end` has not come yet.
    private struct OpenBox {
        var label: String?
        var color: String?
        var members: [Int] = []
        /// `members` again, to look one up in constant time.
        var memberSet: Set<Int> = []
    }

    private var graph = Graph()
    /// The participants in the order of their first mention.
    private var participants = NamedEntries<Participant>()
    /// The frames whose `end` has not come yet, outermost first.
    private var openFrames: [SequenceFrame] = []
    private var openBoxes: [OpenBox] = []

    /// Parse `source`.
    ///
    /// No statement stands for more elements than it names, so the size limit of a
    /// source bounds the graph as well.
    ///
    /// - Throws: `MermaidSyntaxError` for a broken directive; `CancellationError`.
    static func parse(_ source: ScalarText) throws -> ParsedDiagram {
        let preprocessed = try Preprocessor.trimmedLines(of: source)
        var parser = SequenceParser()
        parser.graph.kind = .sequence
        parser.graph.direction = .leftRight
        for line in preprocessed.lines {
            try Task.checkCancellation()
            parser.read(line)
        }
        parser.finish()
        return ParsedDiagram(graph: parser.graph, settings: preprocessed.settings)
    }

    private init() {}

    /// Read one line. Some lines fit several statements, `box->>B: hi` for example,
    /// so the order of the attempts matters.
    private mutating func read(_ line: ScalarText) {
        if line.hasPrefixIgnoringASCIICase("sequencediagram") { return }
        if let declaration = SequenceStatement.declaration(line) {
            declare(declaration)
        } else if let box = SequenceStatement.box(line) {
            openBoxes.append(OpenBox(label: box.label, color: box.color))
        } else if let frame = SequenceStatement.frame(line) {
            openFrame(frame.kind, label: frame.label)
        } else if let section = SequenceStatement.section(line) {
            startSection(section)
        } else if line.equalsIgnoringASCIICase("end") {
            closeBlock()
        } else if let note = SequenceStatement.note(line) {
            add(note)
        } else if let activation = SequenceStatement.activation(line) {
            add(activation)
        } else if line.hasPrefixIgnoringASCIICase("autonumber") {
            graph.sequenceAutonumber = SequenceStatement.firstNumber(line)
        } else if let message = SequenceStatement.message(line) {
            add(message)
        }
    }

    // MARK: Participants

    private mutating func number(of id: String) -> Int {
        participants.number(of: id, newEntry: Participant())
    }

    private mutating func declare(_ declaration: SequenceStatement.Declaration) {
        let number = number(of: declaration.id)
        participants[number].shape = declaration.shape
        if let label = declaration.label { participants[number].label = label }
        guard let box = openBoxes.indices.last,
              openBoxes[box].memberSet.insert(number).inserted
        else { return }
        openBoxes[box].members.append(number)
    }

    // MARK: Frames and boxes

    private mutating func openFrame(_ kind: SequenceFrameKind, label: String?) {
        let start = graph.edges.count
        openFrames.append(SequenceFrame(
            kind: kind,
            sections: [SequenceFrameSection(label: label, startIdx: start, endIdx: start)],
            startIdx: start, endIdx: start
        ))
    }

    /// Start a branch of the innermost frame, if the frame can have one of this sort.
    private mutating func startSection(_ section: SequenceStatement.Section) {
        guard let frame = openFrames.indices.last,
              section.frameKind == nil || section.frameKind == openFrames[frame].kind
        else { return }
        let start = graph.edges.count
        Self.endSection(of: &openFrames[frame], at: start)
        openFrames[frame].sections.append(
            SequenceFrameSection(label: section.label, startIdx: start, endIdx: start)
        )
    }

    /// Let the last section of `frame` end at the message with the number `index`.
    ///
    /// A method of the parser would be given a copy of it while `frame` is changed, and
    /// that would copy all sections of the frame for each branch.
    private static func endSection(of frame: inout SequenceFrame, at index: Int) {
        guard let last = frame.sections.indices.last else { return }
        frame.sections[last].endIdx = index
    }

    /// Close the innermost frame, or the innermost box when no frame is open.
    private mutating func closeBlock() {
        if openFrames.isEmpty { closeBox() } else { closeFrame() }
    }

    private mutating func closeFrame() {
        guard var frame = openFrames.popLast() else { return }
        Self.endSection(of: &frame, at: graph.edges.count)
        frame.endIdx = graph.edges.count
        graph.sequenceFrames.append(frame)
    }

    private mutating func closeBox() {
        guard let box = openBoxes.popLast() else { return }
        graph.sequenceBoxes.append(SequenceBox(
            label: box.label, color: box.color, participants: box.members.map { participants.names[$0] }
        ))
    }

    // MARK: Messages and what stands between them

    private mutating func add(_ note: SequenceNote) {
        var note = note
        note.participants = note.participants.map { id in
            // Number it first: a new name is not in the list before.
            let number = number(of: id)
            return participants.names[number]
        }
        note.index = graph.edges.count
        graph.sequenceNotes.append(note)
    }

    private mutating func add(_ activation: SequenceStatement.Activation) {
        addActivation(activation.kind, of: number(of: activation.id))
    }

    /// Start or end the bar of the participant `number` at the current message.
    private mutating func addActivation(_ kind: SequenceActivationKind, of number: Int) {
        graph.sequenceActivations.append(SequenceActivation(
            participant: participants.names[number], index: graph.edges.count, kind: kind
        ))
    }

    private mutating func add(_ message: SequenceStatement.Message) {
        // The sender comes first, also for an arrow that points left.
        let from = number(of: message.from)
        let to = number(of: message.to)
        if let activation = message.activation { addActivation(activation, of: to) }
        graph.edges.append(Edge(
            from: participants.names[from], to: participants.names[to], label: message.label,
            directed: true, arrowStart: false, arrowEnd: true, style: message.style
        ))
    }

    // MARK: Result

    /// Close what is still open and add the participants.
    private mutating func finish() {
        while !openFrames.isEmpty { closeFrame() }
        while !openBoxes.isEmpty { closeBox() }
        graph.sequenceParticipants = participants.names
        graph.addNodes(participants.indices.map { number in
            let id = participants.names[number]
            return Node(
                id: id, label: participants[number].label ?? id, shape: participants[number].shape
            )
        })
    }
}
