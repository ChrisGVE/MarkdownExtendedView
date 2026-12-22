// LabelObstacles.swift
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

extension LabelPlacement {
    /// The areas around the segments of all edges.
    struct EdgeObstacles {
        /// For each rectangle of `grid`, the index of the edge it belongs to.
        private(set) var owners: [Int] = []
        let grid: ObstacleGrid

        /// The areas within `pad` of the segments of `paths`, one path per edge.
        init(paths: [[LayoutPoint]], pad: Float) {
            var rects: [LayoutRect] = []
            for (edgeIndex, path) in paths.enumerated() {
                for index in path.indices.dropLast() {
                    let (a, b) = (path[index], path[index + 1])
                    let minX = Float.minimum(a.x, b.x) - pad
                    let maxX = Float.maximum(a.x, b.x) + pad
                    let minY = Float.minimum(a.y, b.y) - pad
                    let maxY = Float.maximum(a.y, b.y) + pad
                    owners.append(edgeIndex)
                    rects.append(
                        LayoutRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
                    )
                }
            }
            grid = ObstacleGrid(rects)
        }

        init(owners: [Int], grid: ObstacleGrid) {
            self.owners = owners
            self.grid = grid
        }
    }

    /// The areas of the visible nodes, enlarged by `nodePad`, and of the subgraph
    /// titles, enlarged by `subgraphLabelPad`.
    static func buildLabelObstacles(
        in scene: Scene, nodePad: Float, subgraphLabelPad: Float
    ) -> [LayoutRect] {
        var occupied: [LayoutRect] = []
        for (_, node) in scene.nodes where node.anchorSubgraph == nil && !node.hidden {
            occupied.append(
                LayoutRect(
                    x: node.x - nodePad, y: node.y - nodePad,
                    width: node.width + 2 * nodePad, height: node.height + 2 * nodePad
                )
            )
        }
        for subgraph in scene.subgraphs {
            guard let rect = subgraphLabelRect(subgraph, kind: scene.kind, fontSize: scene.fontSize)
            else { continue }
            occupied.append(
                LayoutRect(
                    x: rect.x - subgraphLabelPad, y: rect.y - subgraphLabelPad,
                    width: rect.width + subgraphLabelPad * 2,
                    height: rect.height + subgraphLabelPad * 2
                )
            )
        }
        return occupied
    }

    /// The areas of the texts of the visible nodes, enlarged by `pad`.
    static func buildNodeTextObstacles(in scene: Scene, pad: Float) -> [LayoutRect] {
        var occupied: [LayoutRect] = []
        for (_, node) in scene.nodes where node.anchorSubgraph == nil && !node.hidden {
            if node.label.width <= 0 || node.label.height <= 0 { continue }
            let centerX = node.x + node.width * 0.5
            let centerY = node.y + node.height * 0.5
            occupied.append(
                LayoutRect(
                    x: centerX - node.label.width * 0.5 - pad,
                    y: centerY - node.label.height * 0.5 - pad,
                    width: node.label.width + pad * 2,
                    height: node.label.height + pad * 2
                )
            )
        }
        return occupied
    }

    /// Where the title of `subgraph` is drawn, or `nil` when it has none.
    private static func subgraphLabelRect(
        _ subgraph: SubgraphLayout, kind: DiagramKind, fontSize: Float
    ) -> LayoutRect? {
        if subgraph.label.unicodeScalars.allSatisfy(\.properties.isWhitespace) { return nil }
        let width = subgraph.labelBlock.width
        let height = subgraph.labelBlock.height
        if width <= 0 || height <= 0 { return nil }
        if kind == .state {
            let headerHeight = Float.maximum(height + fontSize * 0.75, fontSize * 1.4)
            let padX = Float.maximum(fontSize * 0.6, height * 0.35)
            return LayoutRect(
                x: subgraph.x + padX,
                y: subgraph.y + headerHeight / 2 - height / 2,
                width: width, height: height
            )
        }
        return LayoutRect(
            x: subgraph.x + subgraph.width / 2 - width / 2,
            y: subgraph.y + 12,
            width: width, height: height
        )
    }
}
