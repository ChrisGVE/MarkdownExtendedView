// PathGeometry.swift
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

/// Distances between points, rectangles and the straight segments of a path.
extension LabelPlacement {
    static func polylinePathLength(_ path: [LayoutPoint]) -> Float {
        var total: Float = 0
        for index in path.indices.dropLast() {
            let dx = path[index + 1].x - path[index].x
            let dy = path[index + 1].y - path[index].y
            total += (dx * dx + dy * dy).squareRoot()
        }
        return total
    }

    static func pointSegmentDistance(
        _ point: LayoutPoint, _ a: LayoutPoint, _ b: LayoutPoint
    ) -> Float {
        let vx = b.x - a.x
        let vy = b.y - a.y
        let squaredLength = vx * vx + vy * vy
        if squaredLength <= 1e-6 {
            let dx = point.x - a.x
            let dy = point.y - a.y
            return (dx * dx + dy * dy).squareRoot()
        }
        let t = clamp(((point.x - a.x) * vx + (point.y - a.y) * vy) / squaredLength, 0, 1)
        let dx = point.x - (a.x + vx * t)
        let dy = point.y - (a.y + vy * t)
        return (dx * dx + dy * dy).squareRoot()
    }

    /// `PathOutline.distance(to:)` for a single question.
    static func pointPolylineDistance(_ point: LayoutPoint, _ path: [LayoutPoint]) -> Float {
        PathOutline(path).distance(to: point)
    }

    /// `PathOutline.distance(to:)` for a single question.
    static func polylineRectDistance(_ path: [LayoutPoint], _ rect: LayoutRect) -> Float {
        PathOutline(path).distance(to: rect)
    }

    static func pathIntersectsRect(_ path: [LayoutPoint], _ rect: LayoutRect) -> Bool {
        path.indices.dropLast().contains { index in
            segmentIntersectsRect(path[index], path[index + 1], rect)
        }
    }

    static func segmentRectDistance(_ a: LayoutPoint, _ b: LayoutPoint, _ rect: LayoutRect) -> Float {
        if segmentIntersectsRect(a, b, rect) { return 0 }
        let toEnds = Float.minimum(pointRectDistance(a, rect), pointRectDistance(b, rect))
        return Float.minimum(toEnds, cornerDistance(of: rect, a, b))
    }

    /// Distance from the segment to the nearest corner of `rect`.
    ///
    /// The same as four times `pointSegmentDistance`, but in one go.
    private static func cornerDistance(of rect: LayoutRect, _ a: LayoutPoint, _ b: LayoutPoint) -> Float {
        let right = rect.x + rect.width
        let bottom = rect.y + rect.height
        let x = SIMD4<Float>(rect.x, right, right, rect.x)
        let y = SIMD4<Float>(rect.y, rect.y, bottom, bottom)
        let vx = b.x - a.x
        let vy = b.y - a.y
        let squaredLength = vx * vx + vy * vy
        var t = SIMD4<Float>(repeating: 0)
        if !(squaredLength <= 1e-6) {
            t = ((x - a.x) * vx + (y - a.y) * vy) / squaredLength
            t.replace(with: 0, where: t .< 0)
            t.replace(with: 1, where: t .> 1)
        }
        let dx = x - (a.x + vx * t)
        let dy = y - (a.y + vy * t)
        let squared = dx * dx + dy * dy
        return Float.minimum(
            Float.minimum(squared[0], squared[1]), Float.minimum(squared[2], squared[3])
        ).squareRoot()
    }

    private static func pointRectDistance(_ point: LayoutPoint, _ rect: LayoutRect) -> Float {
        let dx = intervalDistance(point.x, rect.x, rect.x + rect.width)
        let dy = intervalDistance(point.y, rect.y, rect.y + rect.height)
        return (dx * dx + dy * dy).squareRoot()
    }

    @inline(__always)
    private static func intervalDistance(_ value: Float, _ low: Float, _ high: Float) -> Float {
        if value < low { return low - value }
        if value > high { return value - high }
        return 0
    }

    private static func segmentIntersectsRect(
        _ a: LayoutPoint, _ b: LayoutPoint, _ rect: LayoutRect
    ) -> Bool {
        if isClearlyApart(a, b, rect) { return false }
        if pointInsideRect(a, rect) || pointInsideRect(b, rect) { return true }
        let corners = Corners(rect)
        return segmentsIntersect(a, b, corners.topLeft, corners.topRight)
            || segmentsIntersect(a, b, corners.topRight, corners.bottomRight)
            || segmentsIntersect(a, b, corners.bottomRight, corners.bottomLeft)
            || segmentsIntersect(a, b, corners.bottomLeft, corners.topLeft)
    }

    /// Whether the rectangle around the segment is so far from `rect` that they cannot
    /// touch, whatever the rounding.
    ///
    /// The sides of `rect` are horizontal or vertical, so the side of such a line on
    /// which a point lies is always computed correctly. What remains are the tolerances
    /// of `segmentsIntersect`, which the margin covers.
    private static func isClearlyApart(_ a: LayoutPoint, _ b: LayoutPoint, _ rect: LayoutRect) -> Bool {
        let size = abs(a.x) + abs(a.y) + abs(b.x) + abs(b.y)
            + abs(rect.x) + abs(rect.y) + abs(rect.width) + abs(rect.height)
        guard rect.width >= 0, rect.height >= 0, size <= largestReach else { return false }
        let margin = 1e-3 + 1e-6 * size
        return Swift.max(a.x, b.x) + margin < rect.x || Swift.min(a.x, b.x) - margin > rect.x + rect.width
            || Swift.max(a.y, b.y) + margin < rect.y || Swift.min(a.y, b.y) - margin > rect.y + rect.height
    }

    private static func pointInsideRect(_ point: LayoutPoint, _ rect: LayoutRect) -> Bool {
        point.x >= rect.x && point.x <= rect.x + rect.width
            && point.y >= rect.y && point.y <= rect.y + rect.height
    }

    private struct Corners {
        let topLeft, topRight, bottomRight, bottomLeft: LayoutPoint

        init(_ rect: LayoutRect) {
            let right = rect.x + rect.width
            let bottom = rect.y + rect.height
            topLeft = LayoutPoint(x: rect.x, y: rect.y)
            topRight = LayoutPoint(x: right, y: rect.y)
            bottomRight = LayoutPoint(x: right, y: bottom)
            bottomLeft = LayoutPoint(x: rect.x, y: bottom)
        }
    }

    /// Which side of the line through `a` and `b` the point `c` lies on: the sign of
    /// the result; 0 on the line.
    private static func orientation(
        _ a: LayoutPoint, _ b: LayoutPoint, _ c: LayoutPoint
    ) -> Float {
        (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
    }

    private static func pointOnSegment(
        _ point: LayoutPoint, _ a: LayoutPoint, _ b: LayoutPoint, tolerance: Float
    ) -> Bool {
        point.x >= Float.minimum(a.x, b.x) - tolerance
            && point.x <= Float.maximum(a.x, b.x) + tolerance
            && point.y >= Float.minimum(a.y, b.y) - tolerance
            && point.y <= Float.maximum(a.y, b.y) + tolerance
    }

    private static func segmentsIntersect(
        _ a: LayoutPoint, _ b: LayoutPoint, _ c: LayoutPoint, _ d: LayoutPoint
    ) -> Bool {
        let eps: Float = 1e-4
        let o1 = orientation(a, b, c)
        let o2 = orientation(a, b, d)
        let o3 = orientation(c, d, a)
        let o4 = orientation(c, d, b)
        let cSeparatesD = (o1 > eps && o2 < -eps) || (o1 < -eps && o2 > eps)
        let aSeparatesB = (o3 > eps && o4 < -eps) || (o3 < -eps && o4 > eps)
        if cSeparatesD && aSeparatesB { return true }
        return (abs(o1) <= eps && pointOnSegment(c, a, b, tolerance: eps))
            || (abs(o2) <= eps && pointOnSegment(d, a, b, tolerance: eps))
            || (abs(o3) <= eps && pointOnSegment(a, c, d, tolerance: eps))
            || (abs(o4) <= eps && pointOnSegment(b, c, d, tolerance: eps))
    }
}
