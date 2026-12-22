// GraphFinalization.swift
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

/// Puts the finished parts of a node-and-edge diagram together.
enum GraphFinalization {

    /// The layout made of the given parts.
    ///
    /// The parts were placed as if ranks advanced to the right or downwards. They are
    /// mirrored here when the graph asks for the opposite direction, and moved to the
    /// margin of the picture. The notes of a state diagram are placed beside their
    /// states at the end; one on the left can get a negative position.
    static func finalizeGraphLayout(
        graph: Graph, nodes: SortedMap<String, NodeLayout>, edges: [EdgeLayout],
        subgraphs: [SubgraphLayout], theme: Theme, config: LayoutConfig
    ) throws -> Layout {
        var nodes = nodes
        var edges = edges
        var subgraphs = subgraphs
        DirectionMirror.applyDirectionMirror(
            graph.direction, nodes: &nodes, edges: &edges, subgraphs: &subgraphs
        )
        LayoutBounds.normalizeLayout(nodes: &nodes, edges: &edges, subgraphs: &subgraphs)

        let notes = graph.kind == .state
            ? try stateNotes(graph.stateNotes, nodes: nodes, theme: theme, config: config) : []
        var (maxX, maxY) = LayoutBounds.boundsWithEdges(
            nodes: nodes, subgraphs: subgraphs, edges: edges
        )
        for note in notes {
            maxX = Float.maximum(maxX, note.x + note.width)
            maxY = Float.maximum(maxY, note.y + note.height)
        }
        return Layout(
            kind: graph.kind, nodes: nodes, edges: edges, subgraphs: subgraphs,
            width: maxX + LayoutConstants.layoutBoundaryPad,
            height: maxY + LayoutConstants.layoutBoundaryPad,
            diagram: .graph(stateNotes: notes)
        )
    }

    /// The notes whose state exists, each centred on the height of its state.
    private static func stateNotes(
        _ notes: [StateNote], nodes: SortedMap<String, NodeLayout>, theme: Theme,
        config: LayoutConfig
    ) throws -> [StateNoteLayout] {
        let padX = theme.fontSize * LayoutConstants.stateNotePadXScale
        let padY = theme.fontSize * LayoutConstants.stateNotePadYScale
        let gap = Float.maximum(
            theme.fontSize * LayoutConstants.stateNoteGapScale, LayoutConstants.stateNoteGapMin
        )
        return try notes.compactMap { note in
            try Task.checkCancellation()
            guard let state = nodes[note.target] else { return nil }
            let label = LayoutText.measureLabel(note.label, theme: theme, config: config)
            let width = label.width + padX * 2
            let height = label.height + padY * 2
            let x: Float
            switch note.position {
            case .leftOf: x = state.x - gap - width
            case .rightOf: x = state.x + state.width + gap
            }
            return StateNoteLayout(
                x: x, y: state.y + state.height / 2 - height / 2, width: width, height: height,
                label: label, position: note.position, target: note.target
            )
        }
    }
}
