// SVGPathData.swift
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

/// Builds the `d` attribute of the path along the points of an edge.
enum SVGPathData {
    /// Straight lines through `points`; empty when there are none.
    static func polyline(_ points: [LayoutPoint]) -> SVGMarkup {
        let points = withoutRepeats(points)
        guard let first = points.first else { return SVGMarkup() }
        var path: SVGMarkup = "M \(coordinates: first)"
        for point in points.dropFirst() {
            path.append(" L \(coordinates: point)")
        }
        return path
    }

    /// A smooth curve steered by `points`, from the first to the last of them.
    ///
    /// This is the `curveBasis` interpolation of the d3 library, an open uniform
    /// cubic B-spline, which Mermaid uses for the edges of mindmaps.
    static func basisCurve(_ points: [LayoutPoint]) -> SVGMarkup {
        let points = withoutRepeats(points)
        guard points.count > 2 else { return polyline(points) }

        // `before` and `current` are the last two control points visited.
        var (before, current) = (points[0], points[1])
        let lead = combine(before, current) { (5.0 * $0 + $1) / 6.0 }
        var path: SVGMarkup = "M \(coordinates: before) L \(coordinates: lead)"
        for next in points.dropFirst(2) {
            let end = LayoutPoint(
                x: (before.x + 4.0 * current.x + next.x) / 6.0,
                y: (before.y + 4.0 * current.y + next.y) / 6.0
            )
            path.append(segment(from: before, to: current, end: end))
            (before, current) = (current, next)
        }
        // The last segment ends as if the final point were there twice.
        let end = combine(before, current) { ($0 + 5.0 * $1) / 6.0 }
        path.append(segment(from: before, to: current, end: end))
        path.append(" L \(coordinates: current)")
        return path
    }

    /// `points` without those that nearly coincide with the one kept before them.
    static func withoutRepeats(_ points: [LayoutPoint]) -> [LayoutPoint] {
        var kept: [LayoutPoint] = []
        kept.reserveCapacity(points.count)
        for point in points {
            if let last = kept.last, abs(last.x - point.x) < 1e-3, abs(last.y - point.y) < 1e-3 {
                continue
            }
            kept.append(point)
        }
        return kept
    }

    /// A cubic segment whose handles divide the line between two control points in
    /// three equal parts.
    private static func segment(from start: LayoutPoint, to control: LayoutPoint, end: LayoutPoint) -> SVGMarkup {
        let first = combine(start, control) { (2.0 * $0 + $1) / 3.0 }
        let second = combine(start, control) { ($0 + 2.0 * $1) / 3.0 }
        return " C \(coordinates: first) \(coordinates: second) \(coordinates: end)"
    }

    /// Apply `body` to the two `x` and to the two `y` coordinates.
    private static func combine(
        _ first: LayoutPoint,
        _ second: LayoutPoint,
        _ body: (Float, Float) -> Float
    ) -> LayoutPoint {
        LayoutPoint(x: body(first.x, second.x), y: body(first.y, second.y))
    }
}

extension SVGMarkup.StringInterpolation {
    /// A point of a path, with three decimals.
    mutating func appendInterpolation(coordinates point: LayoutPoint) {
        appendInterpolation("\(point.x, .three),\(point.y, .three)" as SVGMarkup)
    }
}
