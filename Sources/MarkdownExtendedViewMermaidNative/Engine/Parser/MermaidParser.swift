// MermaidParser.swift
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

/// What the parser makes of a source.
struct ParsedDiagram: Equatable, Sendable {
    var graph: Graph
    /// The settings of the `%%{init: ...}%%` directive, not yet applied.
    var settings: JSONValue?
}

/// Turns Mermaid source text into a `Graph`.
enum MermaidParser {
    /// Check `source` for common mistakes, then parse it.
    ///
    /// The kind is looked at first: a mistake in a diagram that the engine never
    /// draws is not reported as such.
    ///
    /// - Throws: `MermaidError.unsupported` for a kind that has no parser or is
    ///   not recognised; `.parse` for a mistake in the source; `.tooLarge` when a
    ///   short source stands for an excessive number of elements;
    ///   `.internalFailure` where the Rust renderer fails as well.
    ///   `CancellationError` when the task is cancelled.
    static func parse(_ source: String) throws -> ParsedDiagram {
        let text = ScalarText(source)
        guard let kind = DiagramKindDetector.kind(of: text) else {
            do {
                try PreflightValidator.checkDirectivesAboveHeader(of: text)
            } catch let error as MermaidParseError {
                throw MermaidError.parse(error)
            }
            throw MermaidError.unsupported(nil)
        }
        if isNeverDrawn(kind) { throw MermaidError.unsupported(kind) }
        do {
            try PreflightValidator.validate(text)
            return try parseUnchecked(text)
        } catch let error as MermaidParseError {
            throw MermaidError.parse(error)
        } catch let error as MermaidSyntaxError {
            throw MermaidError.parse(.unexpectedToken(
                line: 1, col: 1, found: firstLine(of: text), expected: error.message
            ))
        }
    }

    /// Parse `text` without the checks of `PreflightValidator`.
    ///
    /// - Throws: `MermaidSyntaxError` for a mistake in the source, or
    ///   `MermaidError` and `CancellationError` as described at `parse(_:)`.
    static func parseUnchecked(_ text: ScalarText) throws -> ParsedDiagram {
        for line in Preprocessor.linesOutsideFrontMatter(of: text) {
            _ = try DirectiveReader.settings(in: line.trimmed())
        }
        guard let kind = DiagramKindDetector.kind(of: text) else {
            throw MermaidSyntaxError(message: "unknown or missing Mermaid diagram header")
        }
        switch kind {
        case .flowchart:
            return try FlowchartParser.parse(text)
        case .class:
            return try ClassParser.parse(text)
        case .state:
            return try StateParser.parse(text)
        case .er:
            return try ERParser.parse(text)
        case .sequence:
            return try SequenceParser.parse(text)
        case .pie:
            return try PieParser.parse(text)
        case .gantt:
            return try GanttParser.parse(text)
        default:
            // The kinds never drawn, and those whose parser is still to come.
            throw MermaidError.unsupported(kind)
        }
    }

    /// Whether the engine leaves `kind` out for good.
    static func isNeverDrawn(_ kind: DiagramKind) -> Bool {
        switch kind {
        case .requirement, .c4, .sankey, .zenUML, .block, .packet, .kanban, .architecture,
             .radar, .treemap:
            return true
        case .flowchart, .class, .state, .sequence, .er, .pie, .mindmap, .journey, .timeline,
             .gantt, .gitGraph, .quadrant, .xyChart:
            return false
        }
    }

    private static func firstLine(of text: ScalarText) -> String {
        text.lines().lazy.map { $0.trimmed() }.first { !$0.isEmpty }?.string ?? "<empty>"
    }
}
