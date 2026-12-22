// SVGElements.swift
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

/// The attributes that place the basic shapes, with two decimals.
///
/// The colour, stroke and corner attributes differ from one drawing to the next,
/// so they are written where the shape is drawn.
extension SVGMarkup.StringInterpolation {
    /// `x`, `y`, `width` and `height` of a `<rect>`.
    mutating func appendInterpolation(rect: LayoutRect) {
        appendInterpolation(
            """
            x="\(rect.x, .two)" y="\(rect.y, .two)" \
            width="\(rect.width, .two)" height="\(rect.height, .two)"
            """ as SVGMarkup
        )
    }

    /// `x1`, `y1`, `x2` and `y2` of a `<line>`.
    mutating func appendInterpolation(lineFrom start: LayoutPoint, to end: LayoutPoint) {
        appendInterpolation(
            "x1=\"\(start.x, .two)\" y1=\"\(start.y, .two)\" x2=\"\(end.x, .two)\" y2=\"\(end.y, .two)\"" as SVGMarkup
        )
    }

    /// `cx`, `cy` and `r` of a `<circle>`.
    mutating func appendInterpolation(circleAt center: LayoutPoint, radius: Float) {
        appendInterpolation(
            "cx=\"\(center.x, .two)\" cy=\"\(center.y, .two)\" r=\"\(radius, .two)\"" as SVGMarkup
        )
    }

    /// `cx`, `cy`, `rx` and `ry` of an `<ellipse>`.
    mutating func appendInterpolation(ellipseAt center: LayoutPoint, radiusX: Float, radiusY: Float) {
        appendInterpolation(
            """
            cx="\(center.x, .two)" cy="\(center.y, .two)" \
            rx="\(radiusX, .two)" ry="\(radiusY, .two)"
            """ as SVGMarkup
        )
    }

    /// The value of the `points` attribute of a `<polygon>` or `<polyline>`.
    mutating func appendInterpolation(points: [LayoutPoint]) {
        for (index, point) in points.enumerated() {
            if index > 0 { appendLiteral(" ") }
            appendInterpolation("\(point.x, .two),\(point.y, .two)" as SVGMarkup)
        }
    }

    /// A `stroke-dasharray` attribute with a space before it, or nothing when no
    /// pattern is set or `pattern` is not one.
    ///
    /// The view that shows the diagrams misreads a pattern given in a `style`, so it is
    /// always written as an attribute.
    mutating func appendInterpolation(dashPattern pattern: String?) {
        let lengths = (pattern ?? "").split { $0 == "," || $0.isWhitespace }
        let values = lengths
            .compactMap { FloatText.parse($0.hasSuffix("px") ? $0.dropLast(2) : $0) }
            .filter { $0.isFinite && $0 >= 0 }
        guard values.count == lengths.count, values.contains(where: { $0 > 0 }) else { return }
        appendInterpolation(" stroke-dasharray=\"\(attribute: lengths.joined(separator: " "))\"" as SVGMarkup)
    }

    /// The identifier shared by all elements of the edge at `index`.
    mutating func appendInterpolation(edgeID index: Int) {
        appendInterpolation("edge-\(index)" as SVGMarkup)
    }
}

/// Elements that wrap others.
enum SVGElements {
    /// `content` with the address and the title of `link`, or alone without a link.
    ///
    /// The view that shows the diagrams draws nothing inside an `<a>` element, so the
    /// link is kept as data on a group. It cannot be followed.
    static func linked(_ link: NodeLink?, _ content: SVGMarkup) -> SVGMarkup {
        guard let link else { return content }
        // The address is escaped, not filtered, so that it stays the one the author
        // wrote.
        var markup: SVGMarkup = "<g data-href=\"\(text: link.url)\""
        if let target = link.target {
            markup.append(" data-target=\"\(text: target)\"")
        }
        markup.append(">")
        if let title = link.title {
            markup.append("<title>\(text: title)</title>")
        }
        markup.append(content)
        markup.append("</g>")
        return markup
    }

    /// `content` turned clockwise around `center` by an angle in degrees.
    ///
    /// Use this for text as well. The view that shows the diagrams misplaces a text
    /// that has a `transform` of its own.
    static func rotated(by angle: Float, around center: LayoutPoint, _ content: SVGMarkup) -> SVGMarkup {
        "<g transform=\"rotate(\(angle) \(center.x, .two) \(center.y, .two))\">\(content)</g>"
    }
}
