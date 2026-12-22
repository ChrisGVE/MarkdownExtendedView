// Routing+SegmentGeometry.swift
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
/// Intersection, overlap and distance of straight segments and rectangles.
extension Routing {
    /// Whether `point` lies in `rect` or on its border.
    @inline(__always)
    static func contains(_ rect: LayoutRect, _ point: LayoutPoint) -> Bool {
        point.x >= rect.x && point.x <= rect.x + rect.width
            && point.y >= rect.y && point.y <= rect.y + rect.height
    }

    /// `rect` with every side moved outwards by `pad`.
    static func expanded(_ rect: LayoutRect, by pad: Float) -> LayoutRect {
        LayoutRect(x: rect.x - pad, y: rect.y - pad, width: rect.width + pad * 2, height: rect.height + pad * 2)
    }

    /// Whether the segment from `a` to `b` touches `rect` or lies inside it.
    static func segmentIntersectsRect(from a: LayoutPoint, to b: LayoutPoint, _ rect: LayoutRect) -> Bool {
        let right = rect.x + rect.width
        let bottom = rect.y + rect.height
        if Float.maximum(a.x, b.x) < rect.x || Float.minimum(a.x, b.x) > right
            || Float.maximum(a.y, b.y) < rect.y || Float.minimum(a.y, b.y) > bottom {
            return false
        }
        if contains(rect, a) || contains(rect, b) { return true }
        let topLeft = LayoutPoint(x: rect.x, y: rect.y)
        let topRight = LayoutPoint(x: right, y: rect.y)
        let bottomRight = LayoutPoint(x: right, y: bottom)
        let bottomLeft = LayoutPoint(x: rect.x, y: bottom)
        return segmentsIntersect(a, b, topLeft, topRight)
            || segmentsIntersect(a, b, topRight, bottomRight)
            || segmentsIntersect(a, b, bottomRight, bottomLeft)
            || segmentsIntersect(a, b, bottomLeft, topLeft)
    }

    /// Whether the segments `a`–`b` and `c`–`d` cross or touch.
    static func segmentsIntersect(_ a: LayoutPoint, _ b: LayoutPoint, _ c: LayoutPoint, _ d: LayoutPoint) -> Bool {
        let o1 = orientation(a, b, c)
        let o2 = orientation(a, b, d)
        let o3 = orientation(c, d, a)
        let o4 = orientation(c, d, b)
        if (o1 > 0 && o2 < 0 || o1 < 0 && o2 > 0) && (o3 > 0 && o4 < 0 || o3 < 0 && o4 > 0) {
            return true
        }
        return abs(o1) <= 1e-6 && isInBounds(a, b, c)
            || abs(o2) <= 1e-6 && isInBounds(a, b, d)
            || abs(o3) <= 1e-6 && isInBounds(c, d, a)
            || abs(o4) <= 1e-6 && isInBounds(c, d, b)
    }

    /// Positive when `a`, `b`, `c` turn one way, negative the other way, 0 on a line.
    @inline(__always)
    private static func orientation(_ a: LayoutPoint, _ b: LayoutPoint, _ c: LayoutPoint) -> Float {
        (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
    }

    /// Whether `c` lies in the rectangle spanned by `a` and `b`.
    private static func isInBounds(_ a: LayoutPoint, _ b: LayoutPoint, _ c: LayoutPoint) -> Bool {
        c.x >= Float.minimum(a.x, b.x) - 1e-6 && c.x <= Float.maximum(a.x, b.x) + 1e-6
            && c.y >= Float.minimum(a.y, b.y) - 1e-6 && c.y <= Float.maximum(a.y, b.y) + 1e-6
    }

    /// Length over which the segment `c`–`d` runs on top of `a`–`b`.
    static func collinearOverlapLength(
        _ a: LayoutPoint, _ b: LayoutPoint, _ c: LayoutPoint, _ d: LayoutPoint
    ) -> Float {
        if abs(orientation(a, b, c)) > 1e-6 || abs(orientation(a, b, d)) > 1e-6 { return 0 }
        let dx = b.x - a.x
        let dy = b.y - a.y
        let squaredLength = dx * dx + dy * dy
        if squaredLength < 1e-6 { return 0 }
        let t1 = ((c.x - a.x) * dx + (c.y - a.y) * dy) / squaredLength
        let t2 = ((d.x - a.x) * dx + (d.y - a.y) * dy) / squaredLength
        let first = Float.maximum(Float.minimum(t1, t2), 0)
        let last = Float.minimum(Float.maximum(t1, t2), 1)
        return Float.maximum(last - first, 0) * squaredLength.squareRoot()
    }

    /// Number of crossings of `points` with `existing`, and the length over which
    /// they run on top of each other. Segments that share an end point do not count.
    static func edgeCrossings(
        of points: [LayoutPoint], withExisting existing: [Segment]
    ) -> (crossings: Int, overlap: Float) {
        var crossings = 0
        var overlap: Float = 0
        for segment in PathSegments(points) {
            let a = segment.start
            let b = segment.end
            for other in existing where !shareEndPoint(segment, other) {
                overlap += collinearOverlapLength(a, b, other.start, other.end)
                if segmentsIntersect(a, b, other.start, other.end) { crossings += 1 }
            }
        }
        return (crossings, overlap)
    }

    /// Whether an end of `segment` is also an end of `other`.
    @inline(__always)
    static func shareEndPoint(_ segment: Segment, _ other: Segment) -> Bool {
        isSamePoint(segment.start, other.start) || isSamePoint(segment.start, other.end)
            || isSamePoint(segment.end, other.start) || isSamePoint(segment.end, other.end)
    }

    @inline(__always)
    private static func isSamePoint(_ a: LayoutPoint, _ b: LayoutPoint) -> Bool {
        abs(a.x - b.x) < 1e-6 && abs(a.y - b.y) < 1e-6
    }

    /// Penalty for running closer than `clearance` to the segments of `existing`:
    /// from 0 at that distance to 1 at a crossing, for each pair of segments.
    static func proximityPenalty(
        of points: [LayoutPoint], toExisting existing: [Segment], clearance: Float
    ) -> Float {
        guard clearance > 0 else { return 0 }
        var penalty: Float = 0
        for segment in PathSegments(points) {
            for other in existing {
                let distance = segmentDistance(segment, other)
                if distance < clearance { penalty += (clearance - distance) / clearance }
            }
        }
        return penalty
    }

    private static func segmentDistance(_ a: Segment, _ b: Segment) -> Float {
        if segmentsIntersect(a.start, a.end, b.start, b.end) { return 0 }
        let toB = Float.minimum(
            pointSegmentDistance(a.start, a.end, b.start), pointSegmentDistance(a.start, a.end, b.end)
        )
        let toA = Float.minimum(
            pointSegmentDistance(b.start, b.end, a.start), pointSegmentDistance(b.start, b.end, a.end)
        )
        return Float.minimum(toB, toA)
    }

    /// Distance of `p` from the segment `a`–`b`.
    private static func pointSegmentDistance(_ a: LayoutPoint, _ b: LayoutPoint, _ p: LayoutPoint) -> Float {
        let vx = b.x - a.x
        let vy = b.y - a.y
        let wx = p.x - a.x
        let wy = p.y - a.y
        let squaredLength = vx * vx + vy * vy
        if squaredLength <= 1e-6 { return (wx * wx + wy * wy).squareRoot() }
        let t = clamp((wx * vx + wy * vy) / squaredLength, from: 0, to: 1)
        let dx = p.x - (a.x + t * vx)
        let dy = p.y - (a.y + t * vy)
        return (dx * dx + dy * dy).squareRoot()
    }

    /// Distance of `point` from the nearest place on the path `points`.
    static func polylineDistance(points: [LayoutPoint], to point: LayoutPoint) -> Float {
        if points.count == 1 {
            let dx = points[0].x - point.x
            let dy = points[0].y - point.y
            return (dx * dx + dy * dy).squareRoot()
        }
        var nearest = Float.infinity
        for segment in PathSegments(points) {
            nearest = Float.minimum(nearest, pointSegmentDistance(segment.start, segment.end, point))
        }
        return nearest
    }
}
