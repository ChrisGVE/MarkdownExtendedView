// GraphLabelBounds.swift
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

/// Makes room in the picture for what was placed after its size was determined.
enum GraphLabelBounds {

    /// The area that everything drawn takes.
    private struct Extent {
        var minX: Float = 0
        var minY: Float = 0
        var maxX: Float
        var maxY: Float

        mutating func include(x: Float, y: Float, width: Float, height: Float) {
            minX = Float.minimum(minX, x)
            minY = Float.minimum(minY, y)
            maxX = Float.maximum(maxX, x + width)
            maxY = Float.maximum(maxY, y + height)
        }

        mutating func include(_ point: LayoutPoint) {
            include(x: point.x, y: point.y, width: 0, height: 0)
        }

        mutating func include(
            _ label: TextBlock?, at center: LayoutPoint?, padding: EdgeLabelPadding
        ) {
            guard let label, let center else { return }
            include(
                x: center.x - label.width / 2 - padding.x,
                y: center.y - label.height / 2 - padding.y,
                width: label.width + padding.x * 2, height: label.height + padding.y * 2
            )
        }
    }

    /// Enlarge the picture of a node-and-edge diagram until all labels and notes are
    /// inside, and move everything to positive positions.
    ///
    /// Labels at the ends of edges get the padding of labels in the middle.
    static func finalizeGraphLabelBounds(_ layout: inout Layout) {
        guard case let .graph(notes) = layout.diagram else { return }
        var extent = Extent(maxX: layout.width, maxY: layout.height)
        for (_, node) in layout.nodes {
            extent.include(x: node.x, y: node.y, width: node.width, height: node.height)
        }
        for subgraph in layout.subgraphs {
            extent.include(
                x: subgraph.x, y: subgraph.y, width: subgraph.width, height: subgraph.height
            )
        }
        let padding = EdgeLabelPadding.center(for: layout.kind)
        for edge in layout.edges {
            for point in edge.points { extent.include(point) }
            extent.include(edge.label, at: edge.labelAnchor, padding: padding)
            extent.include(edge.startLabel, at: edge.startLabelAnchor, padding: padding)
            extent.include(edge.endLabel, at: edge.endLabelAnchor, padding: padding)
        }
        for note in notes {
            extent.include(x: note.x, y: note.y, width: note.width, height: note.height)
        }

        let pad = LayoutConstants.layoutBoundaryPad
        let dx = extent.minX < 0 ? -extent.minX + pad : 0
        let dy = extent.minY < 0 ? -extent.minY + pad : 0
        translateGraphLayout(&layout, x: dx, y: dy)
        layout.width = Float.maximum(extent.maxX + dx + pad, layout.width + dx)
        layout.height = Float.maximum(extent.maxY + dy + pad, layout.height + dy)
    }

    /// Move everything that is drawn.
    static func translateGraphLayout(_ layout: inout Layout, x: Float, y: Float) {
        if x == 0, y == 0 { return }
        func move(_ point: inout LayoutPoint) {
            point.x += x
            point.y += y
        }
        func move(_ point: inout LayoutPoint?) {
            point?.x += x
            point?.y += y
        }
        layout.nodes.updateValues { _, node in
            node.x += x
            node.y += y
        }
        for index in layout.subgraphs.indices {
            layout.subgraphs[index].x += x
            layout.subgraphs[index].y += y
        }
        for index in layout.edges.indices {
            for point in layout.edges[index].points.indices {
                move(&layout.edges[index].points[point])
            }
            move(&layout.edges[index].labelAnchor)
            move(&layout.edges[index].startLabelAnchor)
            move(&layout.edges[index].endLabelAnchor)
        }
        if case var .graph(notes) = layout.diagram {
            for index in notes.indices {
                notes[index].x += x
                notes[index].y += y
            }
            layout.diagram = .graph(stateNotes: notes)
        }
    }
}
