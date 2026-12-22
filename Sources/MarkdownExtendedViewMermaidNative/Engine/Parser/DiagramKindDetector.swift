// DiagramKindDetector.swift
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

/// Finds out which kind of diagram a source declares.
enum DiagramKindDetector {
    /// Header keywords, lower-cased, in the order they are tried.
    private static let headers: [(keyword: String, kind: DiagramKind)] = [
        ("sequencediagram", .sequence),
        ("classdiagram", .class),
        ("statediagram", .state),
        ("erdiagram", .er),
        ("pie", .pie),
        ("mindmap", .mindmap),
        ("journey", .journey),
        ("timeline", .timeline),
        ("gantt", .gantt),
        ("requirementdiagram", .requirement),
        ("gitgraph", .gitGraph),
        ("c4", .c4),
        ("c4context", .c4),
        ("c4container", .c4),
        ("c4component", .c4),
        ("c4dynamic", .c4),
        ("c4deployment", .c4),
        ("sankey", .sankey),
        ("quadrantchart", .quadrant),
        ("zenuml", .zenUML),
        ("block", .block),
        ("packet", .packet),
        ("kanban", .kanban),
        ("architecture", .architecture),
        ("radar", .radar),
        ("treemap", .treemap),
        ("xychart", .xyChart),
        ("flowchart", .flowchart),
        ("graph", .flowchart),
    ]

    /// The kind that the first significant line of `source` declares.
    ///
    /// A line that holds an arrow instead of a header starts a flowchart. The
    /// result is `nil` for any other line, and for a source without one.
    static func kind(of source: ScalarText) -> DiagramKind? {
        for raw in Preprocessor.linesOutsideFrontMatter(of: source) {
            let trimmed = raw.trimmed()
            if trimmed.hasPrefix("%%") { continue }
            let line = Preprocessor.removingComment(from: trimmed).trimmed()
            if line.isEmpty { continue }
            let lowercased = line.asciiLowercased()
            if let header = headers.first(where: { startsWithHeader(lowercased, $0.keyword) }) {
                return header.kind
            }
            let arrows = FlowchartEdgePatterns.arrows(in: BracketMask.mask(line))
            return arrows.isEmpty ? nil : .flowchart
        }
        return nil
    }

    /// Whether `line` starts with `keyword` and the keyword ends there, so that
    /// `pie showData` is a pie chart and `pieces` is not.
    private static func startsWithHeader(_ line: ScalarText, _ keyword: String) -> Bool {
        guard let rest = line.dropping(prefix: keyword) else { return false }
        return rest.first.map { !$0.isASCIIAlphanumeric } ?? true
    }
}
