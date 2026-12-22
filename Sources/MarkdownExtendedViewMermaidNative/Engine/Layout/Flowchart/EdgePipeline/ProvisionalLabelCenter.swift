// ProvisionalLabelCenter.swift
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

/// Where the label of an edge probably goes, judged from the two ports alone.
struct ProvisionalLabelCenter {
    let label: TextBlock
    let padding: EdgeLabelPadding
    let kind: DiagramKind
    let direction: Direction
    let nodeSpacing: Float
    /// The points at which the edge touches its nodes.
    let start: LayoutPoint
    let end: LayoutPoint
    /// How far the edge is moved sideways.
    let laneOffset: Float
    /// For an edge that runs straight along the diagram: whether its label is lifted
    /// to the left or upwards rather than to the other side.
    let prefersLowSide: Bool

    /// The middle between the ports. In a flowchart, a label that fills the way
    /// between them is lifted beside it.
    var center: LayoutPoint {
        var center = LayoutPoint(x: (start.x + end.x) * 0.5, y: (start.y + end.y) * 0.5)
        if direction.isHorizontal {
            center.x += laneOffset
        } else {
            center.y += laneOffset
        }
        return kind == .flowchart ? lifted(center) : center
    }

    /// `center`, moved across the direction of the diagram if the way along it is too
    /// short for the label. It stays when both sides would cover a port.
    private func lifted(_ center: LayoutPoint) -> LayoutPoint {
        let isHorizontal = direction.isHorizontal
        let mainSpan = isHorizontal ? abs(end.x - start.x) : abs(end.y - start.y)
        let width = label.width + 2 * padding.x
        let height = label.height + 2 * padding.y
        let margin = Float.maximum(nodeSpacing * 0.35, 14)
        guard (isHorizontal ? width : height) + margin * 2 >= Float.maximum(mainSpan, 1) else { return center }

        let clearance = (isHorizontal ? height : width) * 0.5 + margin
        let sign = preferredSign
        for shift in [sign * clearance, -sign * clearance] {
            let candidate = isHorizontal
                ? LayoutPoint(x: center.x, y: center.y + shift)
                : LayoutPoint(x: center.x + shift, y: center.y)
            if !covers(start, center: candidate) && !covers(end, center: candidate) { return candidate }
        }
        return center
    }

    /// 1 or -1: the side towards which the edge runs or, if it runs straight, the one
    /// given by `prefersLowSide`.
    private var preferredSign: Float {
        let drift = direction.isHorizontal ? end.y - start.y : end.x - start.x
        if abs(drift) > 2 { return drift < 0 ? -1 : 1 }
        return prefersLowSide ? -1 : 1
    }

    /// Whether the padded label at `center` covers `point`.
    private func covers(_ point: LayoutPoint, center: LayoutPoint) -> Bool {
        let halfWidth = label.width * 0.5 + padding.x
        let halfHeight = label.height * 0.5 + padding.y
        return point.x >= center.x - halfWidth && point.x <= center.x + halfWidth
            && point.y >= center.y - halfHeight && point.y <= center.y + halfHeight
    }
}
