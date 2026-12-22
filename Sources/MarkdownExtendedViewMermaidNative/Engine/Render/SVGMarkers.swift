// SVGMarkers.swift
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

/// The arrowheads that stand at the ends of an edge.
enum SVGMarkerShape: CaseIterable, Sendable {
    case arrowEnd
    case arrowStart
    case messageEnd
    case messageStart
    /// Either end of a transition in a state diagram.
    case transition
    case openTriangleEnd
    case openTriangleStart
    case dependencyEnd
    case dependencyStart

    /// How a marker is drawn, in its own coordinates.
    fileprivate struct Geometry {
        /// The point of the marker that stands on the end of the edge.
        let reference: (x: Float, y: Float)
        let scale: Float
        let outline: StaticString
        /// Whether the outline gets a line around it, one unit wide.
        let hasStroke: Bool
    }

    /// Whether the marker points out of the edge at its start as well, as with
    /// `orient="auto-start-reverse"`. The others point in the direction in which the
    /// edge runs at both ends.
    fileprivate var turnsAtStart: Bool { self == .messageEnd }

    /// The geometry of the `<marker>` elements of the Rust renderer. It was tuned by
    /// eye against Mermaid; do not derive it anew.
    ///
    /// A `<marker>` cuts off what leaves its frame. Where that happens, the outline
    /// here is the visible part of the shape together with its line, so it needs no
    /// line and no frame. The triangles that are cut were, in the order of the cases,
    /// `M0 0 L10 5 L0 10z`, `M0 5 L10 10 L10 0z`, `M-1 0 L10 5 L0 10z`,
    /// `M11 0 L0 5 L11 10z` and, without a fill, `M1 7 L18 13 V1Z`.
    fileprivate var geometry: Geometry {
        switch self {
        case .arrowEnd:
            return Geometry(
                reference: (5, 5), scale: 0.8,
                outline: "M0 0 L1.118 0 L10 4.441 L10 5.559 L1.118 10 L0 10 Z", hasStroke: false
            )
        case .arrowStart:
            return Geometry(
                reference: (4.5, 5), scale: 0.8,
                outline: "M10 0 L8.882 0 L0 4.441 L0 5.559 L8.882 10 L10 10 Z", hasStroke: false
            )
        case .messageEnd:
            return Geometry(
                reference: (7.9, 5), scale: 1,
                outline: "M-1 -0.549 L11 4.905 L11 5.059 L-0.425 10.772 L-1 5.025 Z", hasStroke: false
            )
        case .messageStart:
            return Geometry(
                reference: (2.1, 5), scale: 1,
                outline: "M11 -0.549 L-1 4.905 L-1 5.095 L11 10.549 Z", hasStroke: false
            )
        case .transition:
            return Geometry(
                reference: (19, 7), scale: 1, outline: "M19 7 L9 13 L14 7 L9 1 Z", hasStroke: true
            )
        case .openTriangleEnd:
            return Geometry(reference: (1, 7), scale: 1, outline: Self.openTriangle, hasStroke: false)
        case .openTriangleStart:
            return Geometry(reference: (18, 7), scale: 1, outline: Self.openTriangle, hasStroke: false)
        case .dependencyEnd:
            return Geometry(
                reference: (13, 7), scale: 1, outline: "M18 7 L9 13 L14 7 L9 1 Z", hasStroke: true
            )
        case .dependencyStart:
            return Geometry(
                reference: (6, 7), scale: 1, outline: "M5 7 L9 13 L1 7 L9 1 Z", hasStroke: true
            )
        }
    }

    /// The outer edge of the line, then its inner edge in the opposite direction,
    /// which leaves the inside empty.
    private static let openTriangle: StaticString =
        "M0 6.823 L18.5 0.293 L18.5 13.707 L0 7.177 Z M2.502 7 L17.5 12.293 L17.5 1.707 Z"
}

/// Draws the arrowheads of edges.
///
/// They are ordinary shapes and not `<marker>` elements, because the view that shows
/// the diagrams does not draw those.
enum SVGMarkers {
    /// `shape` at an end of the edge along `points`, in the colour of the edge.
    ///
    /// Nothing is drawn for an edge without points.
    static func marker(
        _ shape: SVGMarkerShape,
        on points: [LayoutPoint],
        atStart: Bool,
        color: String
    ) -> SVGMarkup {
        // The path of the edge leaves out points that coincide, so the direction must
        // come from those that remain.
        let points = SVGPathData.withoutRepeats(points)
        guard let end = atStart ? points.first : points.last else { return SVGMarkup() }
        let direction = SVGEdgeMarks.angle(along: points, atStart: atStart)
        let angle = atStart && shape.turnsAtStart ? direction + 180.0 : direction
        let geometry = shape.geometry
        let stroke: SVGMarkup = geometry.hasStroke ? " \(stroke: color) stroke-width=\"1\"" : ""
        return """
            <g transform="translate(\(end.x, .three) \(end.y, .three)) rotate(\(angle, .two)) \
            scale(\(geometry.scale)) translate(\(-geometry.reference.x) \(-geometry.reference.y))">\
            <path d="\(geometry.outline)" \(fill: color)\(stroke)/></g>
            """
    }
}
