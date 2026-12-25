// LayoutInvariants.swift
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

/// Checks the properties of a layout that drawing it relies on: every number is finite,
/// no size is negative, and everything lies inside the picture. Flowcharts have more
/// rules, about parts that must not cover each other.
enum LayoutInvariants {

    /// Every rule that `layout` breaks, or none when it can be drawn.
    ///
    /// Of the parts that only some diagram kinds have, the notes of state diagrams and
    /// those of sequence diagrams are checked.
    static func validateLayoutInvariants(_ layout: Layout) throws -> [LayoutInvariantError] {
        var report = InvariantReport()
        report.checkFinitePositive(layout.width, at: "layout.width")
        report.checkFinitePositive(layout.height, at: "layout.height")
        try checkNodes(of: layout, &report)
        try checkSubgraphs(of: layout, &report)
        try checkEdges(of: layout, &report)
        switch layout.diagram {
        case .graph(let notes):
            checkStateNotes(notes, &report)
        case .sequence(let data):
            try checkSequence(data, of: layout, &report)
        case .pie, .quadrant, .gantt, .gitGraph, .xyChart, .timeline, .journey, .error:
            break
        }
        if layout.kind == .flowchart {
            try checkFlowchart(layout, &report)
        }
        return report.errors
    }

    private static func checkNodes(of layout: Layout, _ report: inout InvariantReport) throws {
        for (id, node) in layout.nodes {
            try Task.checkCancellation()
            let path = "nodes[\(id)]"
            let rect = LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height)
            report.checkRect(rect, at: path)
            report.checkTextBlock(node.label, at: "\(path).label")
            if !node.hidden {
                report.checkInsideLayout(rect, at: path, layout: layout)
            }
        }
    }

    private static func checkSubgraphs(
        of layout: Layout, _ report: inout InvariantReport
    ) throws {
        for (index, subgraph) in layout.subgraphs.enumerated() {
            try Task.checkCancellation()
            let path = "subgraphs[\(index):\(subgraph.label)]"
            let rect = LayoutRect(
                x: subgraph.x, y: subgraph.y, width: subgraph.width, height: subgraph.height
            )
            report.checkRect(rect, at: path)
            report.checkTextBlock(subgraph.labelBlock, at: "\(path).label")
            report.checkInsideLayout(rect, at: path, layout: layout)
        }
    }

    private static func checkEdges(of layout: Layout, _ report: inout InvariantReport) throws {
        for (index, edge) in layout.edges.enumerated() {
            try Task.checkCancellation()
            let path = edgePath(edge, index: index)
            if edge.points.count < 2 {
                report.add("must contain at least two points", at: "\(path).points")
            }
            for (pointIndex, point) in edge.points.enumerated() {
                report.checkPoint(point, at: "\(path).points[\(pointIndex)]")
            }
            let labels = [
                ("label", edge.label, edge.labelAnchor),
                ("start_label", edge.startLabel, edge.startLabelAnchor),
                ("end_label", edge.endLabel, edge.endLabelAnchor),
            ]
            for (name, label, anchor) in labels {
                guard let label else { continue }
                report.checkTextBlock(label, at: "\(path).\(name)")
                report.checkAnchor(anchor, at: "\(path).\(name)_anchor")
            }
        }
    }

    private static func checkStateNotes(
        _ notes: [StateNoteLayout], _ report: inout InvariantReport
    ) {
        for (index, note) in notes.enumerated() {
            let path = "state_notes[\(index)]"
            report.checkRect(
                LayoutRect(x: note.x, y: note.y, width: note.width, height: note.height), at: path
            )
            report.checkTextBlock(note.label, at: "\(path).label")
        }
    }

    static func edgePath(_ edge: EdgeLayout, index: Int) -> String {
        "edges[\(index):\(edge.from)->\(edge.to)]"
    }
}
