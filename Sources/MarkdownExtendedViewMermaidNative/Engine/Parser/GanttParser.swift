// GanttParser.swift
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

/// Parses Gantt charts.
///
/// The parser reads one line at a time. A line with a colon that starts with no keyword
/// is a task. The settings of dates and of the axis are skipped.
struct GanttParser {
    private var graph = Graph()
    /// The label of each task by its id; `nil` for an id that so far only another task
    /// names.
    private var labels = NamedEntries<String?>()
    /// The id of the task before, in the same section.
    private var previousTask: String?

    /// Statements that change nothing in the picture.
    private static let skipped = [
        "gantt", "dateformat", "axisformat", "tickinterval", "todaymarker", "excludes", "includes",
    ]

    /// Parse `text`.
    ///
    /// - Throws: `MermaidSyntaxError` for a broken directive; `CancellationError`.
    static func parse(_ text: ScalarText) throws -> ParsedDiagram {
        let preprocessed = try Preprocessor.trimmedLines(of: text)
        var parser = GanttParser()
        parser.graph.kind = .gantt
        parser.graph.direction = .leftRight
        parser.graph.ganttDisplayMode = frontMatterValue(of: "displayMode", in: text)
        for line in preprocessed.lines {
            try Task.checkCancellation()
            parser.read(line)
        }
        parser.addNodes()
        return ParsedDiagram(graph: parser.graph, settings: preprocessed.settings)
    }

    private init() {}

    private mutating func read(_ line: ScalarText) {
        if line.hasPrefixIgnoringASCIICase("title") {
            let title = line.dropFirst("title".count).trimmed()
            if !title.isEmpty { graph.ganttTitle = title.string }
        } else if Self.skipped.contains(where: line.hasPrefixIgnoringASCIICase) {
            return
        } else if line.hasPrefixIgnoringASCIICase("section") {
            openSection(line.dropFirst("section".count).trimmed().string)
        } else if let (before, after) = line.splitOnce(":") {
            let label = before.trimmed()
            if !label.isEmpty { addTask(label.string, GanttTaskMetadata(after)) }
        }
    }

    private mutating func openSection(_ label: String) {
        graph.subgraphs.append(
            Subgraph(id: "section_\(graph.subgraphs.count)", label: label, nodes: [])
        )
        graph.ganttSections.append(label)
        previousTask = nil
    }

    private mutating func addTask(_ label: String, _ metadata: GanttTaskMetadata) {
        let id = metadata.id ?? "gantt_\(labels.names.count)"
        let details = metadata.details
        labels[labels.number(of: id, newEntry: nil)] =
            details.isEmpty ? label : "\(label)\n\(details.joined(separator: " | "))"
        graph.ganttTasks.append(GanttTask(
            id: id, label: label, start: metadata.start, duration: metadata.duration,
            after: metadata.after, section: graph.ganttSections.last, status: metadata.status
        ))
        if let section = graph.subgraphs.indices.last {
            graph.subgraphs[section].nodes.append(id)
        }
        if let after = metadata.after {
            _ = labels.number(of: after, newEntry: nil)
            graph.edges.append(Self.edge(from: after, to: id, isDependency: true))
        } else if let previousTask {
            graph.edges.append(Self.edge(from: previousTask, to: id, isDependency: false))
        }
        previousTask = id
    }

    /// A dependency is an arrow. A plain line joins tasks that only follow each other in
    /// the source.
    private static func edge(from: String, to: String, isDependency: Bool) -> Edge {
        Edge(
            from: from, to: to, directed: isDependency, arrowStart: false, arrowEnd: isDependency,
            style: .solid
        )
    }

    /// Add a node for every task and for every id that only an `after` names.
    private mutating func addNodes() {
        graph.addNodes(labels.indices.map { number in
            let id = labels.names[number]
            return Node(id: id, label: labels[number] ?? id, shape: .rectangle)
        })
    }

    /// The first value of `key` in the front matter of `source` that is not empty.
    private static func frontMatterValue(of key: String, in source: ScalarText) -> String? {
        var isInside = false
        for line in source.lines() {
            let trimmed = line.trimmed()
            if trimmed.equals("---") {
                if isInside { return nil }
                isInside = true
            } else if isInside, let (name, value) = trimmed.splitOnce(":"), name.trimmed().equals(key) {
                let value = value.trimmed()
                if !value.isEmpty { return value.string }
            }
        }
        return nil
    }
}

/// What follows the colon of a task, such as `done, a1, 2026-01-01, 5d`.
///
/// The parts may stand in any order and are told apart by their form alone. So an id that
/// ends like a duration, as `build` does, or that holds a hyphen is not taken for an id.
struct GanttTaskMetadata {
    private(set) var id: String?
    /// All parts but the id and the dependency, as written.
    private(set) var details: [String] = []
    /// The id of the task this one follows, in lower case whatever the source has.
    private(set) var after: String?
    private(set) var status: GanttStatus?
    /// The first part that looks like a date.
    private(set) var start: String?
    /// The first other part that looks like a duration.
    private(set) var duration: String?

    init(_ text: ScalarText) {
        for part in text.pieces(separatedBy: { $0 == "," }) {
            let token = part.trimmed()
            if !token.isEmpty { read(token) }
        }
    }

    private mutating func read(_ token: ScalarText) {
        let lowercased = token.asciiLowercased()
        if let dependency = lowercased.dropping(prefix: "after ") {
            after = dependency.trimmed().string
            return
        }
        let status = Self.status(lowercased)
        let isDate = Self.looksLikeDate(token)
        let isDuration = Self.looksLikeDuration(token)
        if status == nil, !isDate, !isDuration, id == nil {
            id = token.string
            return
        }
        self.status = status ?? self.status
        details.append(token.string)
        if isDate, start == nil {
            start = token.string
        } else if isDuration, duration == nil {
            duration = token.string
        }
    }

    private static func status(_ word: ScalarText) -> GanttStatus? {
        switch word.string {
        case "done": return .done
        case "active": return .active
        case "crit": return .crit
        case "milestone": return .milestone
        default: return nil
        }
    }

    private static func looksLikeDate(_ token: ScalarText) -> Bool {
        token.contains { $0 == "-" || $0 == "/" || $0 == "." }
    }

    private static func looksLikeDuration(_ token: ScalarText) -> Bool {
        guard let last = token.last?.asciiLowercased else { return false }
        return "dhwmy".unicodeScalars.contains(last)
    }
}
