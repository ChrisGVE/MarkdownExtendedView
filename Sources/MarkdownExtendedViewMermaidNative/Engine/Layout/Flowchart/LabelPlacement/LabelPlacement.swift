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
}
