// DirectionMirror.swift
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

/// Turns a layout made left to right or top down into one that runs the other way.
enum DirectionMirror {

    /// Mirror the layout for `.rightLeft` and `.bottomTop`; leave the others as they are.
    ///
    /// The axis is chosen from the nodes and subgraphs alone, so a route that passes
    /// outside of them gets a negative position. Labels at the ends of edges are
    /// placed later and are not mirrored.
    static func applyDirectionMirror(
        _ direction: Direction, nodes: inout SortedMap<String, NodeLayout>,
        edges: inout [EdgeLayout], subgraphs: inout [SubgraphLayout]
    ) {
        let bounds = LayoutBounds.boundsWithoutPadding(nodes: nodes, subgraphs: subgraphs)
        switch direction {
        case .rightLeft:
            nodes.updateValues { _, node in node.x = bounds.maxX - node.x - node.width }
            mirror(&edges, coordinate: \.x, limit: bounds.maxX)
            for index in subgraphs.indices {
                subgraphs[index].x = bounds.maxX - subgraphs[index].x - subgraphs[index].width
            }
        case .bottomTop:
            nodes.updateValues { _, node in node.y = bounds.maxY - node.y - node.height }
            mirror(&edges, coordinate: \.y, limit: bounds.maxY)
            for index in subgraphs.indices {
                subgraphs[index].y = bounds.maxY - subgraphs[index].y - subgraphs[index].height
            }
        case .leftRight, .topDown:
            break
        }
    }

    private static func mirror(
        _ edges: inout [EdgeLayout], coordinate: WritableKeyPath<LayoutPoint, Float>, limit: Float
    ) {
        for index in edges.indices {
            for point in edges[index].points.indices {
                let old = edges[index].points[point][keyPath: coordinate]
                edges[index].points[point][keyPath: coordinate] = limit - old
            }
            if let anchor = edges[index].labelAnchor {
                edges[index].labelAnchor?[keyPath: coordinate] = limit - anchor[keyPath: coordinate]
            }
        }
    }
}
