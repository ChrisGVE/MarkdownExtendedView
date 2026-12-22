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
    /// pattern is set.
    mutating func appendInterpolation(dashPattern pattern: String?) {
        guard let pattern else { return }
        appendInterpolation(" stroke-dasharray=\"\(attribute: pattern)\"" as SVGMarkup)
    }

    /// The identifier shared by all elements of the edge at `index`.
    mutating func appendInterpolation(edgeID index: Int) {
        appendInterpolation("edge-\(index)" as SVGMarkup)
    }
}

/// Elements that wrap others.
enum SVGElements {
    /// `content` inside an anchor for `link`, or `content` alone without a link.
    static func linked(_ link: NodeLink?, _ content: SVGMarkup) -> SVGMarkup {
        guard let link else { return content }
        var markup: SVGMarkup = "<a \(linkAttributes(link))>"
        if let title = link.title {
            markup.append("<title>\(text: title)</title>")
        }
        markup.append(content)
        markup.append("</a>")
        return markup
    }

    /// The attributes of the anchor for `link`.
    static func linkAttributes(_ link: NodeLink) -> SVGMarkup {
        // The address is escaped, not filtered, so that it still leads to the page
        // the author named.
        var markup: SVGMarkup = "href=\"\(text: link.url)\" xlink:href=\"\(text: link.url)\""
        if let target = link.target {
            markup.append(" target=\"\(text: target)\"")
            if target == "_blank" {
                markup.append(" rel=\"noopener noreferrer\"")
            }
        }
        return markup
    }
}
