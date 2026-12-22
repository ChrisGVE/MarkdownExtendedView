// LabelPlacement.swift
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

/// Places the labels of edges so that they stay beside their own edge and keep
/// clear of nodes, of other edges and of each other.
///
/// The functions work on geometry alone. Each keeps the name of its counterpart
/// in the module `layout::label_placement` of the Rust renderer, along with its
/// constants, pass counts and order of evaluation: the placement is a search in
/// which each of these decides which of two nearly equal positions wins.
enum LabelPlacement {
    /// The size of the picture; its top left corner is the origin.
    struct Bounds: Equatable {
        var width: Float
        var height: Float
    }

    /// What the labels have to be placed around.
    struct Scene {
        let kind: DiagramKind
        let fontSize: Float
        let nodes: SortedMap<String, NodeLayout>
        let subgraphs: [SubgraphLayout]
    }

    /// Set the anchor of every label in `layout`.
    ///
    /// Afterwards every edge with a label has a `labelAnchor`, and every edge with
    /// a start or end label has the anchor of that label, unless its path is too
    /// short to have a direction there.
    ///
    /// Only node-and-edge diagrams are handled; other layouts are left as they
    /// are. `config` is not read, because the only kind that configures its label
    /// padding is the requirement diagram, which the engine does not draw.
    static func resolveAllLabelPositions(
        in layout: inout Layout, theme: Theme, config: LayoutConfig
    ) throws {
        guard case .graph = layout.diagram else { return }
        let scene = Scene(
            kind: layout.kind, fontSize: theme.fontSize,
            nodes: layout.nodes, subgraphs: layout.subgraphs
        )
        let bounds = Bounds(width: layout.width, height: layout.height)

        // Centre labels of a flowchart may have to stack outside the picture, above
        // all several long labels on parallel edges. The bounds are recomputed after
        // the placement, so these labels are not held inside. Endpoint labels are:
        // they belong to the side of a node and gain nothing from a larger picture.
        try resolveCenterLabels(
            of: &layout.edges, in: scene, bounds: layout.kind == .flowchart ? nil : bounds
        )
        try resolveEndpointLabels(of: &layout.edges, in: scene, bounds: bounds)
    }
}
