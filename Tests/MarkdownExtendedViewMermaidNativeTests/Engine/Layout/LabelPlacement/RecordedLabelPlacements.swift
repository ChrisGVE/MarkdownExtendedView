// RecordedLabelPlacements.swift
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

import XCTest
@testable import MarkdownExtendedViewMermaidNative

/// A layout as it was before the Rust renderer placed its labels, and the same layout
/// afterwards.
struct RecordedLabelPlacement {
    let name: String
    let fontSize: Float
    let before: Layout
    let after: Layout
}

/// Reads the files in `Fixtures/LabelPlacement`.
///
/// They were recorded by a program linked with mermaid-rs-renderer 0.2.2 (commit
/// 25e03e8), which copied the layout, called `resolve_all_label_positions` and wrote
/// down both states:
///
/// - `diagrams.txt`: the flowchart, class, state and entity-relationship diagrams in
///   `Fixtures/Mermaid`, and generated diagrams with many labels;
/// - `random.txt`: random rectangles and paths of all four kinds;
/// - `crowded.txt`: flowchart labels with too little room, for situations that the router
///   does not produce.
///
/// Fields are separated by tabs. A field with several numbers separates them by
/// spaces; each number is the bit pattern of a `Float`, in hexadecimal, and `-` stands
/// for a missing label or position.
///
///     case      name, kind, font size with width and height of the picture
///     node      area with size of the text, `hidden` or `anchor` (of a subgraph)
///     subgraph  area with size of the title, `untitled`
///     edge      indices of its nodes, path, size of the centre, start and end label,
///               centre label position before, then centre, start and end label
///               position after
enum RecordedLabelPlacements {
    static func all(in file: String) throws -> [RecordedLabelPlacement] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/LabelPlacement")
            .appendingPathComponent(file)
        return try all(inFileAt: url)
    }

    static func all(inFileAt url: URL) throws -> [RecordedLabelPlacement] {
        var groups: [[[String]]] = []
        for line in try String(contentsOf: url, encoding: .utf8).split(separator: "\n") {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
            if fields[0] == "case" { groups.append([]) }
            groups[groups.count - 1].append(fields.map(String.init))
        }
        return try groups.map(placement)
    }

    private static func placement(_ lines: [[String]]) throws -> RecordedLabelPlacement {
        let header = lines[0]
        let sizes = try floats(header[3])
        var before = Layout(
            kind: try XCTUnwrap(DiagramKind(rawValue: header[2])), nodes: SortedMap(), edges: [],
            subgraphs: [], width: sizes[1], height: sizes[2], diagram: .graph(stateNotes: [])
        )
        var after = before
        for line in lines.dropFirst() {
            switch line[0] {
            case "node":
                let node = try node(line, index: before.nodes.count)
                before.nodes[node.id] = node
            case "subgraph":
                before.subgraphs.append(try subgraph(line))
            default:
                let (edge, placedEdge) = try edge(line)
                before.edges.append(edge)
                after.edges.append(placedEdge)
            }
        }
        after.nodes = before.nodes
        after.subgraphs = before.subgraphs
        return RecordedLabelPlacement(
            name: header[1], fontSize: sizes[0], before: before, after: after
        )
    }

    private static func node(_ line: [String], index: Int) throws -> NodeLayout {
        let values = try floats(line[1])
        var node = NodeLayout.plain(
            id: nodeID(index), LayoutRect(values[0], values[1], values[2], values[3]),
            label: .sized(values[4], values[5])
        )
        node.hidden = line[2] == "hidden"
        node.anchorSubgraph = line[2] == "anchor" ? 0 : nil
        return node
    }

    private static func subgraph(_ line: [String]) throws -> SubgraphLayout {
        let values = try floats(line[1])
        return SubgraphLayout(
            label: line[2] == "untitled" ? "  " : "Title",
            labelBlock: .sized(values[4], values[5]), nodes: [],
            x: values[0], y: values[1], width: values[2], height: values[3], style: NodeStyle()
        )
    }

    private static func edge(_ line: [String]) throws -> (before: EdgeLayout, after: EdgeLayout) {
        let ends = line[1].split(separator: " ").compactMap { Int($0) }
        let path = try floats(line[2])
        var before = EdgeLayout.plain(
            from: nodeID(ends[0]), to: nodeID(ends[1]),
            points: stride(from: 0, to: path.count, by: 2).map {
                LayoutPoint(path[$0], path[$0 + 1])
            },
            label: try label(line[3]), startLabel: try label(line[4]), endLabel: try label(line[5])
        )
        before.labelAnchor = try point(line[6])
        var after = before
        after.labelAnchor = try point(line[7])
        after.startLabelAnchor = try point(line[8])
        after.endLabelAnchor = try point(line[9])
        return (before, after)
    }

    /// An id for the node at `index`; the ids sort in the order of the indices.
    private static func nodeID(_ index: Int) -> String {
        String(index + 100_000)
    }

    private static func floats(_ field: String) throws -> [Float] {
        try field.split(separator: " ").map { try RenderGoldens.float(bits: $0) }
    }

    private static func label(_ field: String) throws -> TextBlock? {
        if field == "-" { return nil }
        let values = try floats(field)
        return .sized(values[0], values[1])
    }

    private static func point(_ field: String) throws -> LayoutPoint? {
        if field == "-" { return nil }
        let values = try floats(field)
        return LayoutPoint(values[0], values[1])
    }
}
