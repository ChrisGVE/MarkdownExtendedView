// SVGLabelBackground.swift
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

/// Decides whether the label of an edge needs a background.
///
/// A label that keeps clear of its edge is drawn without one. The test is the gap
/// between the route of the edge and the rectangle of the label.
enum SVGLabelBackground {
    /// Where along its edge a label stands.
    enum Position: Sendable {
        case center
        case start
        case end
    }

    /// The background of a label of the given size, with padding on every side.
    static func rect(
        around center: LayoutPoint,
        width: Float,
        height: Float,
        paddingX: Float,
        paddingY: Float
    ) -> LayoutRect {
        let width = Float.maximum(width + paddingX * 2.0, 0.0)
        let height = Float.maximum(height + paddingY * 2.0, 0.0)
        return LayoutRect(x: center.x - width * 0.5, y: center.y - height * 0.5, width: width, height: height)
    }

    /// Whether the background `rect` is to be shown behind the label.
    static func isVisible(
        _ rect: LayoutRect,
        for position: Position,
        along points: [LayoutPoint],
        in kind: DiagramKind
    ) -> Bool {
        if points.count < 2 || rect.width <= 0.0 || rect.height <= 0.0 { return true }
        let gap = gap(between: points, and: rect)
        switch (position, kind) {
        case (.center, .flowchart): return gap <= 1.2
        case (.center, .sequence): return gap <= min(max(rect.height * 0.16, 1.2), 2.4)
        case (.center, .requirement): return gap <= 1.0
        case (.center, _): return gap <= 0.9
        case (_, .sequence): return gap <= min(max(rect.height * 0.12, 0.6), 1.4)
        case (_, .flowchart), (_, .requirement): return gap <= 0.35
        default: return false
        }
    }

    /// The shortest distance from the route `points` to `rect`; 0 when they meet,
    /// and infinite for a route of fewer than two points.
    static func gap(between points: [LayoutPoint], and rect: LayoutRect) -> Float {
        var shortest = Float.infinity
        for (start, end) in zip(points, points.dropFirst()) {
            shortest = Float.minimum(shortest, distance(from: rect, toSegment: start, end))
            if shortest <= 1e-6 { return 0.0 }
        }
        return shortest
    }

    private static func distance(from rect: LayoutRect, toSegment a: LayoutPoint, _ b: LayoutPoint) -> Float {
        if meets(rect, segment: a, b) { return 0.0 }
        var shortest = Float.minimum(distance(from: a, to: rect), distance(from: b, to: rect))
        for corner in corners(of: rect) {
            shortest = Float.minimum(shortest, distance(from: corner, toSegment: a, b))
        }
        return shortest
    }

    private static func distance(from point: LayoutPoint, to rect: LayoutRect) -> Float {
        let right = rect.x + rect.width
        let bottom = rect.y + rect.height
        let dx = point.x < rect.x ? rect.x - point.x : (point.x > right ? point.x - right : 0.0)
        let dy = point.y < rect.y ? rect.y - point.y : (point.y > bottom ? point.y - bottom : 0.0)
        return (dx * dx + dy * dy).squareRoot()
    }

    private static func distance(
        from point: LayoutPoint,
        toSegment a: LayoutPoint,
        _ b: LayoutPoint
    ) -> Float {
        let (abX, abY) = (b.x - a.x, b.y - a.y)
        let squaredLength = abX * abX + abY * abY
        var nearest = a
        if squaredLength > 1e-9 {
            let position = ((point.x - a.x) * abX + (point.y - a.y) * abY) / squaredLength
            let clamped = min(max(position, 0.0), 1.0)
            nearest = LayoutPoint(x: a.x + abX * clamped, y: a.y + abY * clamped)
        }
        let (dx, dy) = (point.x - nearest.x, point.y - nearest.y)
        return (dx * dx + dy * dy).squareRoot()
    }

    // MARK: - Intersection

    /// The corners, clockwise from the top left.
    private static func corners(of rect: LayoutRect) -> [LayoutPoint] {
        let right = rect.x + rect.width
        let bottom = rect.y + rect.height
        return [
            LayoutPoint(x: rect.x, y: rect.y),
            LayoutPoint(x: right, y: rect.y),
            LayoutPoint(x: right, y: bottom),
            LayoutPoint(x: rect.x, y: bottom),
        ]
    }

    private static func meets(_ rect: LayoutRect, segment a: LayoutPoint, _ b: LayoutPoint) -> Bool {
        if contains(rect, a) || contains(rect, b) { return true }
        let corners = corners(of: rect)
        return zip(corners, corners[1...] + corners[..<1]).contains { cross(a, b, $0, $1) }
    }

    private static func contains(_ rect: LayoutRect, _ point: LayoutPoint) -> Bool {
        point.x >= rect.x && point.x <= rect.x + rect.width
            && point.y >= rect.y && point.y <= rect.y + rect.height
    }

    /// Whether the segments `ab` and `cd` have a point in common.
    private static func cross(_ a: LayoutPoint, _ b: LayoutPoint, _ c: LayoutPoint, _ d: LayoutPoint) -> Bool {
        let tolerance: Float = 1e-6
        let sideOfC = side(of: c, from: a, b)
        let sideOfD = side(of: d, from: a, b)
        let sideOfA = side(of: a, from: c, d)
        let sideOfB = side(of: b, from: c, d)

        if abs(sideOfC) < tolerance, spans(a, b, c, tolerance) { return true }
        if abs(sideOfD) < tolerance, spans(a, b, d, tolerance) { return true }
        if abs(sideOfA) < tolerance, spans(c, d, a, tolerance) { return true }
        if abs(sideOfB) < tolerance, spans(c, d, b, tolerance) { return true }
        return (sideOfC > 0.0) != (sideOfD > 0.0) && (sideOfA > 0.0) != (sideOfB > 0.0)
    }

    /// Positive when `point` lies clockwise from the line through `a` and `b`,
    /// negative on the other side, and 0 on the line.
    private static func side(of point: LayoutPoint, from a: LayoutPoint, _ b: LayoutPoint) -> Float {
        (b.x - a.x) * (point.y - a.y) - (b.y - a.y) * (point.x - a.x)
    }

    /// Whether `point` is in the bounding box of `a` and `b`.
    private static func spans(_ a: LayoutPoint, _ b: LayoutPoint, _ point: LayoutPoint, _ tolerance: Float) -> Bool {
        point.x >= Float.minimum(a.x, b.x) - tolerance
            && point.x <= Float.maximum(a.x, b.x) + tolerance
            && point.y >= Float.minimum(a.y, b.y) - tolerance
            && point.y <= Float.maximum(a.y, b.y) + tolerance
    }
}
