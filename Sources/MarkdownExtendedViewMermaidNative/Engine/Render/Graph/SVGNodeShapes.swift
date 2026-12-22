// SVGNodeShapes.swift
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

/// Draws the outlines of nodes, without their labels.
enum SVGNodeShapes {
    /// The outline of `node`, in the colours of its style or else of the theme.
    static func outline(of node: NodeLayout, theme: Theme, config: LayoutConfig) -> SVGMarkup {
        let pen = Pen(node: node, theme: theme)
        let frame = LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height)
        switch node.shape {
        case .rectangle, .actorBox: return box(frame, corner: "3", pen)
        case .forkJoin: return box(frame, corner: "2", pen)
        case .roundRect: return box(frame, corner: "10", pen)
        case .stadium: return box(frame, corner: "\(frame.height / 2.0, .two)", pen)
        case .text: return box(frame, corner: "6", pen)
        case .subroutine: return subroutine(frame, pen)
        case .cylinder: return cylinder(frame, pen)
        case .circle, .doubleCircle: return circle(node, pen, theme: theme)
        case .mindmapDefault: return mindmapDefault(frame, node: node, pen, config: config.mindmap)
        case .diamond, .hexagon, .parallelogram, .parallelogramAlt, .trapezoid, .trapezoidAlt, .asymmetric:
            return "<polygon points=\"\(points: corners(of: node.shape, in: frame))\" \(pen.outline)/>"
        }
    }

    /// The width to draw a line with. One from the source that is no width, such as
    /// `stroke-width:inf`, counts as none.
    static func strokeWidth(_ width: Float?, default standard: Float) -> Float {
        guard let width, width.isFinite, width >= 0 else { return standard }
        return width
    }

    /// Whether `node` is the filled circle where a state diagram starts.
    static func isStart(_ node: NodeLayout) -> Bool {
        node.id.utf8.starts(with: "__start_".utf8)
    }

    /// Whether `node` is the ringed circle where a state diagram ends.
    static func isEnd(_ node: NodeLayout) -> Bool {
        node.id.utf8.starts(with: "__end_".utf8)
    }

    /// Whether `label` shows nothing.
    static func isBlank(_ label: TextBlock) -> Bool {
        label.lines.allSatisfy { FloatText.trimmed($0[...]).isEmpty }
    }

    /// The attributes that outlines are drawn with.
    private struct Pen {
        let fill: String
        let stroke: String
        let strokeWidth: Float
        let dashes: String?

        init(node: NodeLayout, theme: Theme) {
            fill = node.style.fill ?? theme.primaryColor
            stroke = node.style.stroke ?? theme.primaryBorderColor
            strokeWidth = SVGNodeShapes.strokeWidth(node.style.strokeWidth, default: 1.0)
            dashes = node.style.strokeDasharray
        }

        /// The attributes of a closed shape.
        var outline: SVGMarkup { outline(fill: fill, stroke: stroke) }

        func outline(fill: String, stroke: String) -> SVGMarkup {
            """
            \(fill: fill) \(stroke: stroke) stroke-width="\(strokeWidth)"\(dashPattern: dashes)\(Self.roundEnds)
            """
        }

        /// The attributes of a line inside a shape, which is never dashed.
        var line: SVGMarkup { "\(stroke: stroke) stroke-width=\"\(strokeWidth)\"\(Self.roundEnds)" }

        static let roundEnds: SVGMarkup = " stroke-linejoin=\"round\" stroke-linecap=\"round\""
    }

    // MARK: - Shapes with straight sides

    private static func box(_ frame: LayoutRect, corner: SVGMarkup, _ pen: Pen) -> SVGMarkup {
        "<rect \(rect: frame) rx=\"\(corner)\" ry=\"\(corner)\" \(pen.outline)/>"
    }

    /// The corners of a polygon, clockwise from the left end of its top side.
    private static func corners(of shape: NodeShape, in frame: LayoutRect) -> [LayoutPoint] {
        let (x, y, w, h) = (frame.x, frame.y, frame.width, frame.height)
        let (right, bottom, middle) = (x + w, y + h, y + h / 2.0)
        let slope = w * 0.18
        let corners: [(Float, Float)]
        switch shape {
        case .diamond:
            let center = x + w / 2.0
            corners = [(center, y), (right, middle), (center, bottom), (x, middle)]
        case .hexagon:
            let (first, second) = (x + w * 0.25, x + w * 0.75)
            corners = [(first, y), (second, y), (right, middle), (second, bottom), (first, bottom), (x, middle)]
        case .parallelogram:
            corners = [(x + slope, y), (right, y), (right - slope, bottom), (x, bottom)]
        case .parallelogramAlt:
            corners = [(x, y), (right - slope, y), (right, bottom), (x + slope, bottom)]
        case .trapezoid:
            corners = [(x + slope, y), (right - slope, y), (right, bottom), (x, bottom)]
        case .trapezoidAlt:
            corners = [(x, y), (right, y), (right - slope, bottom), (x + slope, bottom)]
        case .asymmetric:
            let shoulder = right - w * 0.22
            corners = [(x, y), (shoulder, y), (right, middle), (shoulder, bottom), (x, bottom)]
        default:
            corners = []
        }
        return corners.map { LayoutPoint(x: $0.0, y: $0.1) }
    }

    /// A box with a second line inside its left and right sides.
    private static func subroutine(_ frame: LayoutRect, _ pen: Pen) -> SVGMarkup {
        var markup = box(frame, corner: "6", pen)
        let (top, bottom) = (frame.y + 2.0, frame.y + frame.height - 2.0)
        for x in [frame.x + 6.0, frame.x + frame.width - 6.0] {
            markup.append(
                "<line \(lineFrom: LayoutPoint(x: x, y: top), to: LayoutPoint(x: x, y: bottom)) \(pen.line)/>"
            )
        }
        return markup
    }

    // MARK: - Round shapes

    private static func cylinder(_ frame: LayoutRect, _ pen: Pen) -> SVGMarkup {
        let centerX = frame.x + frame.width / 2.0
        let (radiusX, radiusY) = (frame.width / 2.0, min(max(frame.height * 0.12, 6.0), 14.0))
        let top = LayoutPoint(x: centerX, y: frame.y + radiusY)
        let bottom = LayoutPoint(x: centerX, y: frame.y + frame.height - radiusY)
        let side = LayoutRect(
            x: frame.x, y: top.y, width: frame.width, height: Float.maximum(frame.height - 2.0 * radiusY, 0.0)
        )
        return """
            <ellipse \(ellipseAt: top, radiusX: radiusX, radiusY: radiusY) \(pen.outline)/>\
            <rect \(rect: side) \(pen.outline)/>\
            <ellipse \(ellipseAt: bottom, radiusX: radiusX, radiusY: radiusY) \
            \(pen.outline(fill: "none", stroke: pen.stroke))/>
            """
    }

    /// One circle or two, one inside the other. Those without a label mark the start
    /// and the end of a state diagram and are filled.
    private static func circle(_ node: NodeLayout, _ pen: Pen, theme: Theme) -> SVGMarkup {
        let center = LayoutPoint(x: node.x + node.width / 2.0, y: node.y + node.height / 2.0)
        let radius = Float.minimum(node.width, node.height) / 2.0
        let colors = circleColors(node, pen, theme: theme)
        var markup: SVGMarkup = """
            <circle \(circleAt: center, radius: radius) \(pen.outline(fill: colors.fill, stroke: colors.stroke))/>
            """
        let innerRadius = radius - 4.0
        guard node.shape == .doubleCircle, innerRadius > 0.0 else { return markup }
        let isMark = isBlank(node.label) || isEnd(node)
        let innerFill = isMark ? theme.background : "none"
        let innerStroke = isMark ? theme.background : colors.stroke
        markup.append(
            """
            <circle \(circleAt: center, radius: innerRadius) \(fill: innerFill) \(stroke: innerStroke) \
            stroke-width="\(isMark ? 1.2 : 1.0 as Float)"\(Pen.roundEnds)/>
            """
        )
        return markup
    }

    private static func circleColors(
        _ node: NodeLayout, _ pen: Pen, theme: Theme
    ) -> (fill: String, stroke: String) {
        if isStart(node) { return (theme.lineColor, theme.lineColor) }
        if isEnd(node) { return (theme.primaryBorderColor, theme.primaryBorderColor) }
        guard isBlank(node.label) else { return (pen.fill, pen.stroke) }
        return node.shape == .circle
            ? (theme.primaryTextColor, theme.primaryTextColor)
            : (theme.primaryBorderColor, theme.background)
    }

    /// A box with round corners and a faint line along its bottom side.
    private static func mindmapDefault(
        _ frame: LayoutRect, node: NodeLayout, _ pen: Pen, config: MindmapConfig
    ) -> SVGMarkup {
        let corner = Float.maximum(config.defaultCornerRadius, 0.0)
        let height = Float.maximum(frame.height - 2.0 * corner, 0.0)
        let width = Float.maximum(frame.width - 2.0 * corner, 0.0)
        let bottom = frame.y + frame.height
        let lineY = bottom - Float.maximum(pen.strokeWidth, 0.8)
        let start = LayoutPoint(x: frame.x, y: lineY)
        let end = LayoutPoint(x: frame.x + frame.width, y: lineY)
        return """
            <path d="M\(frame.x, .two) \(bottom - corner, .two) v\(-height, .two) \
            q0,\(-corner, .two) \(corner, .two),\(-corner, .two) h\(width, .two) \
            q\(corner, .two),0 \(corner, .two),\(corner, .two) v\(height, .two) \
            q0,\(corner, .two) \(-corner, .two),\(corner, .two) h\(-width, .two) \
            q\(-corner, .two),0 \(-corner, .two),\(-corner, .two) Z" \(pen.outline)/>\
            <line \(lineFrom: start, to: end) \(stroke: node.style.lineColor ?? pen.stroke, opacity: 0.35) \
            stroke-width="\(config.dividerLineWidth, .two)"/>
            """
    }
}
