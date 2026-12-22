// EndpointLabels.swift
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
    /// Set the anchors of the labels at the start and at the end of the edges.
    ///
    /// The centre labels have to be placed already.
    static func resolveEndpointLabels(
        of edges: inout [EdgeLayout], in scene: Scene, bounds: Bounds
    ) throws {
        guard edges.contains(where: { $0.startLabel != nil || $0.endLabel != nil }) else { return }
        let kind = scene.kind
        let nodes = endpointNodeObstacles(in: scene)
        var occupied = ObstacleGrid(nodes)
        let centerPadding = EdgeLabelPadding.center(for: kind)
        for edge in edges {
            guard let label = edge.label, let center = edge.labelAnchor else { continue }
            let box = LabelBox(label, padding: centerPadding)
            occupied.append(box.obstacleRect(at: center, kind: kind))
        }
        let edgeObstacles = EdgeObstacles(
            paths: edges.map(\.points), pad: Float.maximum(scene.fontSize * 0.35, centerPadding.y)
        )
        let offset = endpointLabelOffset(kind: kind, fontSize: scene.fontSize)

        for index in edges.indices {
            try Task.checkCancellation()
            for isStart in [true, false] {
                guard let label = isStart ? edges[index].startLabel : edges[index].endLabel else {
                    continue
                }
                let box = endpointLabelBox(label, kind: kind, fontSize: scene.fontSize)
                // The context is not kept: `occupied` would be copied when it changes.
                guard let center = edgeEndpointLabelPositionWithAvoid(
                    of: box, atStart: isStart, offset: offset,
                    in: LabelPenaltyContext(
                        kind: kind, occupied: occupied, nodeObstacleCount: nodes.count,
                        edgeObstacles: edgeObstacles, edgeIndex: index,
                        ownPath: edges[index].points, bounds: bounds
                    )
                ) else { continue }
                if isStart {
                    edges[index].startLabelAnchor = center
                } else {
                    edges[index].endLabelAnchor = center
                }
                occupied.append(box.obstacleRect(at: center, kind: kind))
            }
        }
    }

    /// Labels at the ends of an edge may come closer to nodes than centre labels,
    /// above all in class diagrams, where multiplicities stand right beside the node.
    private static func endpointNodeObstacles(in scene: Scene) -> [LayoutRect] {
        let padding = EdgeLabelPadding.center(for: scene.kind)
        let generalPad = Float.maximum(
            scene.fontSize * 0.45, Float.maximum(padding.x, padding.y)
        )
        let nodePad: Float
        switch scene.kind {
        case .class: nodePad = Float.maximum(scene.fontSize * 0.12, 1.5) * 0.4
        case .state: nodePad = generalPad * 0.65
        default: nodePad = generalPad
        }
        return buildLabelObstacles(
            in: scene, nodePad: nodePad, subgraphLabelPad: Float.maximum(scene.fontSize * 0.35, 3)
        )
    }

    /// How far a label is from the end of its edge, both along and across it.
    private static func endpointLabelOffset(kind: DiagramKind, fontSize: Float) -> Float {
        switch kind {
        case .class: return Float.maximum(fontSize * 0.18, 2.8)
        case .flowchart: return Float.maximum(fontSize * 0.75, 9)
        default: return Float.maximum(fontSize * 0.6, 8)
        }
    }

    /// The size of an endpoint label. State diagrams draw it smaller than measured.
    private static func endpointLabelBox(
        _ label: TextBlock, kind: DiagramKind, fontSize: Float
    ) -> LabelBox {
        let scale = kind == .state ? Float.minimum(fontSize * 0.85 / fontSize, 1) : 1
        return LabelBox(
            width: label.width * scale, height: label.height * scale,
            padding: EdgeLabelPadding.endpoint(for: kind)
        )
    }
}
