// LabelBox.swift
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
    /// The size of a label together with the space to keep free around its text.
    struct LabelBox: Equatable {
        var width: Float
        var height: Float
        var padding: EdgeLabelPadding

        init(width: Float, height: Float, padding: EdgeLabelPadding) {
            self.width = width
            self.height = height
            self.padding = padding
        }

        init(_ label: TextBlock, padding: EdgeLabelPadding) {
            self.init(width: label.width, height: label.height, padding: padding)
        }

        /// The box of the text alone.
        var withoutPadding: LabelBox {
            LabelBox(width: width, height: height, padding: EdgeLabelPadding(x: 0, y: 0))
        }

        var halfWidth: Float { width * 0.5 + padding.x }

        var halfHeight: Float { height * 0.5 + padding.y }

        /// Area of the text, at least 1 so that it can be divided by.
        var area: Float { Float.maximum(width * height, 1) }

        /// Turns a distance into one relative to the size of the label.
        var span: Float { width + height + 1 }

        func rect(at center: LayoutPoint) -> LayoutRect {
            LayoutRect(
                x: center.x - width / 2 - padding.x,
                y: center.y - height / 2 - padding.y,
                width: width + 2 * padding.x,
                height: height + 2 * padding.y
            )
        }

        /// The area that another label must keep clear of.
        func obstacleRect(at center: LayoutPoint, kind: DiagramKind) -> LayoutRect {
            let rect = self.rect(at: center)
            return kind == .flowchart ? inflateRect(rect, by: flowchartLabelClearancePad) : rect
        }

        /// How far the box reaches from its centre along the unit vector (`x`, `y`).
        func extent(alongX x: Float, y: Float) -> Float {
            abs(x) * halfWidth + abs(y) * halfHeight
        }

        /// `center`, moved so that the box lies inside `bounds`.
        ///
        /// It stays where it is along an axis on which the box is larger than the
        /// picture, and altogether when there are no bounds.
        func clamped(_ center: LayoutPoint, to bounds: Bounds?) -> LayoutPoint {
            guard let bounds, !(bounds.width <= 0 || bounds.height <= 0) else { return center }
            let maxX = bounds.width - width * 0.5 - padding.x
            let maxY = bounds.height - height * 0.5 - padding.y
            return LayoutPoint(
                x: maxX < halfWidth ? center.x : clamp(center.x, halfWidth, maxX),
                y: maxY < halfHeight ? center.y : clamp(center.y, halfHeight, maxY)
            )
        }
    }
}
