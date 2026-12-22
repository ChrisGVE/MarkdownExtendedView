// GraphNormalization.swift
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

/// Prepares a parsed graph for the layout.
enum GraphNormalization {

    /// `graph` with a node for every id that an edge names.
    ///
    /// A node that was missing is a rectangle labelled with its id. It comes after the
    /// nodes that the graph has, in the order of the edges.
    static func normalizeGraphForLayout(_ graph: Graph) -> Graph {
        let needsNodes = graph.edges.contains {
            !graph.nodes.contains($0.from) || !graph.nodes.contains($0.to)
        }
        guard needsNodes else { return graph }
        var normalized = graph
        for edge in graph.edges {
            normalized.ensureNode(edge.from)
            normalized.ensureNode(edge.to)
        }
        return normalized
    }
}
