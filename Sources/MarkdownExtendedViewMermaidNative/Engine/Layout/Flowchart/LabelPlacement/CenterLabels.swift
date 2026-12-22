// CenterLabels.swift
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
    /// The centre labels of a diagram. Every array has one entry per edge.
    struct CenterLabels {
        /// `nil` for an edge without a label.
        let boxes: [LabelBox?]
        /// Where the labels are; `nil` until a label is placed.
        var centers: [LayoutPoint?]
        let paths: [PathOutline]

        init(edges: [EdgeLayout], padding: EdgeLabelPadding) {
            boxes = edges.map { edge in edge.label.map { LabelBox($0, padding: padding) } }
            centers = edges.map(\.labelAnchor)
            paths = edges.map { PathOutline($0.points) }
        }

        /// The label of edge `index`, when it has one that is already placed.
        func placed(_ index: Int) -> (box: LabelBox, center: LayoutPoint)? {
            guard let box = boxes[index], let center = centers[index] else { return nil }
            return (box, center)
        }

        /// What places for the label of edge `index` are judged against, when `occupied`
        /// holds the nodes and the labels to keep clear of. The one at `ignoredIndex` does
        /// not count.
        ///
        /// Pass the result on without keeping it. While it exists, `occupied` is shared,
        /// and adding a label to it would copy it.
        func penaltyContext(
            for index: Int, occupied: ObstacleGrid, ignoring ignoredIndex: Int? = nil,
            around obstacles: CenterLabelObstacles
        ) -> LabelPenaltyContext {
            LabelPenaltyContext(
                kind: obstacles.kind, occupied: occupied, nodeObstacleCount: obstacles.nodes.rects.count,
                edgeObstacles: obstacles.edges, edgeIndex: index, ownPath: paths[index],
                bounds: obstacles.bounds, ignoredIndex: ignoredIndex
            )
        }

        var overlapScore: CenterLabelOverlapScore {
            CenterLabelOverlapScore(
                rects: boxes.indices.compactMap { index in
                    placed(index).map { $0.box.rect(at: $0.center) }
                }
            )
        }
    }

    /// What the centre labels keep clear of, besides each other. It does not change
    /// while they are placed.
    struct CenterLabelObstacles {
        let kind: DiagramKind
        let bounds: Bounds?
        let nodes: RectIndex
        let edges: EdgeObstacles

        init(scene: Scene, bounds: Bounds?, paths: [PathOutline], padding: EdgeLabelPadding) {
            kind = scene.kind
            self.bounds = bounds
            var nodes = buildLabelObstacles(
                in: scene,
                nodePad: centerLabelNodeObstaclePad(
                    kind: scene.kind, fontSize: scene.fontSize, padding: padding
                ),
                subgraphLabelPad: Float.maximum(scene.fontSize * 0.35, 3)
            )
            if scene.kind == .flowchart {
                let pad = Float.maximum(scene.fontSize * 0.2, 2)
                nodes += buildNodeTextObstacles(in: scene, pad: pad)
            }
            self.nodes = RectIndex(nodes)
            edges = EdgeObstacles(
                paths: paths.map(\.points), pad: Float.maximum(scene.fontSize * 0.35, padding.y)
            )
        }
    }
}
