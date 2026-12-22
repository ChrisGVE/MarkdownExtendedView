// Subgraphs.swift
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
/// Sizes and places subgraphs and their members.
///
/// The passes run between the ranking of the nodes and the routing of the edges.
/// Some of them move the members of a subgraph; the last ones compute its box. A
/// member listed twice in a subgraph is moved twice by the passes that shift nodes.
enum Subgraphs {

    /// The style of a subgraph: its classes in the order they were given, then its own.
    static func resolveSubgraphStyle(_ subgraph: Subgraph, graph: Graph) -> NodeStyle {
        var style = NodeStyle()
        guard let id = subgraph.id else { return style }
        for className in graph.subgraphClasses[id] ?? [] {
            if let classStyle = graph.classDefs[className] {
                NodeStyles.mergeNodeStyle(classStyle, into: &style)
            }
        }
        if let ownStyle = graph.subgraphStyles[id] {
            NodeStyles.mergeNodeStyle(ownStyle, into: &style)
        }
        return style
    }
}

extension Subgraph {
    /// Whether the subgraph is one of the parallel regions of a composite state.
    var isRegion: Bool {
        guard let id else { return false }
        return hasBlankLabel && id.utf8.starts(with: "__region_".utf8)
    }

    /// Whether there is nothing to draw as the title.
    var hasBlankLabel: Bool {
        label.unicodeScalars.allSatisfy(\.isSpace)
    }
}
