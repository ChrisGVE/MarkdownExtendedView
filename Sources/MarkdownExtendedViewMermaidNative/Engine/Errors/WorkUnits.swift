// WorkUnits.swift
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

/// Counts what a diagram is made of, to refuse one too large to lay out.
enum WorkUnits {
    /// Check that `graph` stays within the `Limits`.
    ///
    /// - Throws: `MermaidError.tooLarge`.
    static func check(_ graph: Graph) throws {
        guard count(in: graph) <= limit(for: graph.kind) else { throw MermaidError.tooLarge }
    }

    /// Most work units a diagram of `kind` may have.
    static func limit(for kind: DiagramKind) -> Int {
        isMadeOfNodes(kind) ? Limits.maxNodes : Limits.maxWorkUnits
    }

    /// The number of elements in the collections that a diagram of this kind is
    /// drawn from.
    ///
    /// Some of these kinds also keep nodes in `graph.nodes`: a mindmap repeats all
    /// of its nodes there. Those are not counted a second time.
    static func count(in graph: Graph) -> Int {
        switch graph.kind {
        case .sequence:
            // One frame can have any number of branches.
            return graph.sequenceParticipants.count + graph.edges.count
                + graph.sequenceFrames.reduce(0) { $0 + 1 + $1.sections.count }
                + graph.sequenceNotes.count + graph.sequenceActivations.count
                + graph.sequenceBoxes.count
        case .mindmap:
            return graph.mindmap.nodes.count
        case .pie:
            return graph.pieSlices.count
        case .gantt:
            return graph.ganttTasks.count
        case .gitGraph:
            return graph.gitgraph.commits.count + graph.gitgraph.branches.count
        case .timeline:
            // One moment can hold any number of events.
            return graph.timeline.sections.count
                + graph.timeline.events.reduce(0) { $0 + 1 + $1.events.count }
        case .journey:
            // The tasks are nodes, the sections subgraphs.
            return graph.nodes.count + graph.subgraphs.count
        case .xyChart:
            return graph.xychart.xAxisCategories.count
                + graph.xychart.series.reduce(0) { $0 + 1 + $1.values.count }
        case .quadrant:
            return graph.quadrant.points.count
        case .flowchart, .class, .state, .er, .requirement, .c4, .sankey, .zenUML, .block,
             .packet, .kanban, .architecture, .radar, .treemap:
            return graph.nodes.count
        }
    }

    /// Whether a diagram of `kind` is a set of nodes laid out in ranks.
    private static func isMadeOfNodes(_ kind: DiagramKind) -> Bool {
        switch kind {
        case .flowchart, .class, .state, .er: return true
        default: return false
        }
    }
}
