// LayoutBounds.swift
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

/// Measures how far a layout reaches, and moves it to where the picture begins.
enum LayoutBounds {

    /// The largest x and y of the nodes, the visible subgraphs and the routes.
    ///
    /// Neither is below 0. Routes count because they can pass outside of the nodes.
    static func boundsWithEdges(
        nodes: SortedMap<String, NodeLayout>, subgraphs: [SubgraphLayout], edges: [EdgeLayout]
    ) -> (maxX: Float, maxY: Float) {
        var maxX: Float = 0
        var maxY: Float = 0
        for (_, node) in nodes {
            maxX = Float.maximum(maxX, node.x + node.width)
            maxY = Float.maximum(maxY, node.y + node.height)
        }
        for subgraph in subgraphs where !isInvisible(subgraph) {
            maxX = Float.maximum(maxX, subgraph.x + subgraph.width)
            maxY = Float.maximum(maxY, subgraph.y + subgraph.height)
        }
        for edge in edges {
            for point in edge.points {
                maxX = Float.maximum(maxX, point.x)
                maxY = Float.maximum(maxY, point.y)
            }
        }
        return (maxX, maxY)
    }

    /// The largest x and y of the nodes and the visible subgraphs.
    static func boundsWithoutPadding(
        nodes: SortedMap<String, NodeLayout>, subgraphs: [SubgraphLayout]
    ) -> (maxX: Float, maxY: Float) {
        boundsWithEdges(nodes: nodes, subgraphs: subgraphs, edges: [])
    }

    /// Whether a subgraph has no label, no outline and no background.
    private static func isInvisible(_ subgraph: SubgraphLayout) -> Bool {
        subgraph.style.stroke == "none" && subgraph.style.fill == "none"
            && subgraph.label.unicodeScalars.allSatisfy(\.isSpace)
    }

    /// Move everything so that the topmost and leftmost parts are at the margin.
    ///
    /// Labels at the ends of edges are placed later and are not moved.
    static func normalizeLayout(
        nodes: inout SortedMap<String, NodeLayout>, edges: inout [EdgeLayout],
        subgraphs: inout [SubgraphLayout]
    ) {
        var minX = Float.greatestFiniteMagnitude
        var minY = Float.greatestFiniteMagnitude
        for (_, node) in nodes {
            minX = Float.minimum(minX, node.x)
            minY = Float.minimum(minY, node.y)
        }
        for subgraph in subgraphs {
            minX = Float.minimum(minX, subgraph.x)
            minY = Float.minimum(minY, subgraph.y)
        }
        for edge in edges {
            for point in edge.points {
                minX = Float.minimum(minX, point.x)
                minY = Float.minimum(minY, point.y)
            }
        }
        guard minX.isFinite, minY.isFinite else { return }

        let shiftX = LayoutConstants.layoutBoundaryPad - minX
        let shiftY = LayoutConstants.layoutBoundaryPad - minY
        if abs(shiftX) < 1e-3, abs(shiftY) < 1e-3 { return }
        translate(x: shiftX, y: shiftY, nodes: &nodes, edges: &edges, subgraphs: &subgraphs)
    }

    private static func translate(
        x: Float, y: Float, nodes: inout SortedMap<String, NodeLayout>,
        edges: inout [EdgeLayout], subgraphs: inout [SubgraphLayout]
    ) {
        nodes.updateValues { _, node in
            node.x += x
            node.y += y
        }
        for index in edges.indices {
            edges[index].labelAnchor?.x += x
            edges[index].labelAnchor?.y += y
            for point in edges[index].points.indices {
                edges[index].points[point].x += x
                edges[index].points[point].y += y
            }
        }
        for index in subgraphs.indices {
            subgraphs[index].x += x
            subgraphs[index].y += y
        }
    }
}
