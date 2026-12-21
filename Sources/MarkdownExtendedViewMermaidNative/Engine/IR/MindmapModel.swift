// MindmapModel.swift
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

/// The outline of a mindmap node.
enum MindmapNodeType: Equatable, Sendable {
    case `default`
    case roundedRect
    case rect
    case circle
    case cloud
    case bang
    case hexagon
}

/// A node of a mindmap tree.
struct MindmapNode: Equatable, Sendable {
    var id: String
    var label: String
    /// Depth in the tree; the root is at 0.
    var level: Int
    /// Index of the top-level branch the node belongs to; `nil` for the root.
    var section: Int?
    var nodeType: MindmapNodeType
    var icon: String?
    /// Unused by the parser, which records classes in `Graph.nodeClasses`.
    var cssClass: String?
    /// Ids of the child nodes, in source order.
    var children: [String]
}

/// The content of a mindmap.
struct MindmapData: Equatable, Sendable {
    var nodes: [MindmapNode] = []
    var rootId: String?
}
