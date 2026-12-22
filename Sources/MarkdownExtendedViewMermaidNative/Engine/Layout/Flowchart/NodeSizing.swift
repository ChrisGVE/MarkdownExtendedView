// NodeSizing.swift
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

/// Computes the size of a node from its label and its shape.
enum NodeSizing {

    /// The width and height of a node of `shape` that holds `label`.
    static func shapeSize(
        _ shape: NodeShape, label: TextBlock, config: LayoutConfig, theme: Theme, kind: DiagramKind
    ) -> (width: Float, height: Float) {
        let padding = labelPadding(shape, label: label, config: config, theme: theme, kind: kind)
        var width = label.width + padding.x * 2
        var height = label.height + padding.y * 2

        switch shape {
        case .diamond:
            // Mermaid draws a diamond as a square sized by the longer side.
            width = Float.maximum(width, height) * LayoutConstants.diamondScale
            height = width
        case .forkJoin:
            width = Float.maximum(width, LayoutConstants.forkJoinMinWidth)
            height = Float.maximum(
                config.nodePaddingY * LayoutConstants.forkJoinHeightScale,
                LayoutConstants.forkJoinMinHeight
            )
        case .circle, .doubleCircle:
            width = isEmpty(label)
                ? Float.maximum(
                    config.nodePaddingY * LayoutConstants.circleEmptyHeightScale,
                    LayoutConstants.circleEmptyMinSize
                )
                : Float.maximum(width, height)
            height = width
        case .roundRect:
            width *= LayoutConstants.roundRectWidthScale
            height *= LayoutConstants.roundRectHeightScale
        case .cylinder:
            width *= LayoutConstants.cylinderScale
            height *= LayoutConstants.cylinderScale
        case .hexagon:
            width *= LayoutConstants.hexagonWidthScale
            height *= LayoutConstants.hexagonHeightScale
        case .trapezoid, .trapezoidAlt, .asymmetric:
            width *= LayoutConstants.trapezoidWidthScale
        case .rectangle, .stadium, .subroutine, .actorBox, .parallelogram, .parallelogramAlt,
            .mindmapDefault, .text:
            break
        }

        if kind == .class {
            height = Float.maximum(height, theme.fontSize * LayoutConstants.classMinHeightScale)
        }
        return (width, height)
    }

    /// The space between a label and the outline, on each side.
    private static func labelPadding(
        _ shape: NodeShape, label: TextBlock, config: LayoutConfig, theme: Theme, kind: DiagramKind
    ) -> (x: Float, y: Float) {
        if kind == .state {
            return (
                Float.maximum(
                    theme.fontSize * LayoutConstants.statePadXScale,
                    label.width * LayoutConstants.statePadXLabelRatio
                ),
                Float.maximum(
                    theme.fontSize * LayoutConstants.statePadYScale,
                    label.height * LayoutConstants.statePadYLabelRatio
                )
            )
        }
        let shapeFactors = shapePaddingFactors(shape)
        let kindFactors: (x: Float, y: Float)
        switch kind {
        case .class: kindFactors = (hasDividerLine(label) ? 0.85 : 0.4, 0.8)
        case .er: kindFactors = (1.05, 1.15)
        default: kindFactors = (1, 1)
        }
        return (
            config.nodePaddingX * shapeFactors.x * kindFactors.x,
            config.nodePaddingY * shapeFactors.y * kindFactors.y
        )
    }

    /// Factors on the padding for shapes that keep their label closer.
    private static func shapePaddingFactors(_ shape: NodeShape) -> (x: Float, y: Float) {
        switch shape {
        case .stadium: return (0.43, 0.5)
        case .subroutine: return (0.54, 0.5)
        case .parallelogram: return (0.894, 0.5)
        case .parallelogramAlt: return (0.904, 0.5)
        default: return (1, 1)
        }
    }

    /// Whether one line of the label is `---`, which separates the parts of a class.
    static func hasDividerLine(_ label: TextBlock) -> Bool {
        label.lines.contains { ScalarText($0).trimmed().equals("---") }
    }

    /// Whether the label is a single line without text.
    static func isEmpty(_ label: TextBlock) -> Bool {
        label.lines.count == 1 && label.lines[0].unicodeScalars.allSatisfy(\.isSpace)
    }
}
