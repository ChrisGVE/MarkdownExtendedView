// SVGEdgeMarks.swift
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

import Foundation

/// Draws the marks at the ends of edges that are elements of their own instead of
/// markers.
enum SVGEdgeMarks {
    /// Written out because `180 / Float.pi` divides by a rounded number.
    private static let degreesPerRadian: Float = 57.29577951308232

    /// The direction of an edge at one of its ends, in degrees clockwise from the
    /// positive x axis; 0 for a route of fewer than two points.
    static func angle(along points: [LayoutPoint], atStart: Bool) -> Float {
        guard points.count >= 2 else { return 0.0 }
        let index = atStart ? 0 : points.count - 2
        let (from, to) = (points[index], points[index + 1])
        return atan2(to.y - from.y, to.x - from.x) * degreesPerRadian
    }

    /// A filled triangle with its tip at `tip`, pointing in the direction `angle`.
    static func arrowhead(at tip: LayoutPoint, angle: Float, color: String, strokeWidth: Float) -> SVGMarkup {
        let length = min(max(strokeWidth * 2.2 + 6.0, 6.0), 14.0)
        let half = length * 0.6
        return """
            <g transform="translate(\(tip.x, .two) \(tip.y, .two)) rotate(\(angle, .two))">\
            <polygon points="0,0 \(-length, .two),\(half, .two) \(-length, .two),\(-half, .two)" \
            fill="\(attribute: color)" stroke="\(attribute: color)" \
            stroke-width="\(strokeWidth)" stroke-linejoin="round" stroke-linecap="round"/></g>
            """
    }

    /// `decoration` at the end `point` of an edge that runs there in the direction
    /// `angle`.
    static func decoration(
        _ decoration: EdgeDecoration,
        at point: LayoutPoint,
        angle: Float,
        color: String,
        strokeWidth: Float,
        atStart: Bool
    ) -> SVGMarkup {
        // Diamonds are drawn to the right of the point, so they turn back at the end
        // of an edge. The other marks do not turn.
        let turnsBack = !atStart && (decoration == .diamond || decoration == .diamondFilled)
        let rotation = turnsBack ? angle + 180.0 : angle
        let stroke: SVGMarkup = "stroke=\"\(attribute: color)\" stroke-width=\"\(strokeWidth)\""
        return """
            <g transform="translate(\(point.x, .two) \(point.y, .two)) rotate(\(rotation, .two))">\
            \(shape(of: decoration, color: color, stroke: stroke))</g>
            """
    }

    /// The outline of a decoration placed at the origin, for an edge that runs along
    /// the positive x axis.
    private static func shape(of decoration: EdgeDecoration, color: String, stroke: SVGMarkup) -> SVGMarkup {
        func path(_ data: StaticString) -> SVGMarkup {
            "<path d=\"\(data)\" fill=\"none\" \(stroke) stroke-linejoin=\"round\" stroke-linecap=\"round\"/>"
        }
        func diamond(fill: SVGMarkup) -> SVGMarkup {
            """
            <polygon points="0,0 9,6 18,0 9,-6" fill="\(fill)" \(stroke) \
            stroke-linejoin="round" stroke-linecap="round"/>
            """
        }
        let zero: SVGMarkup = "<circle cx=\"-4\" cy=\"0\" r=\"4\" fill=\"none\" \(stroke)/>"

        switch decoration {
        case .circle: return "<circle cx=\"0\" cy=\"0\" r=\"5\" fill=\"none\" \(stroke)/>"
        case .cross: return path("M -5 -5 L 5 5 M -5 5 L 5 -5")
        case .diamond: return diamond(fill: "none")
        case .diamondFilled: return diamond(fill: "\(attribute: color)")
        case .crowsFootOne: return path("M 0 -6 L 0 6 M 5 -6 L 5 6")
        case .crowsFootZeroOne: return "<g>\(zero)\(path("M 4 -6 L 4 6"))</g>"
        case .crowsFootMany: return path("M 0 -6 L 0 6 M 0 0 L 8 -6 M 0 0 L 8 6")
        case .crowsFootZeroMany: return "<g>\(zero)\(path("M 4 0 L 12 -6 M 4 0 L 12 6"))</g>"
        }
    }
}
