// SequencePathGeometry.swift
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

/// Distances between points, areas and the paths of messages.
///
/// `LabelPlacement` has functions like these for node-and-edge diagrams. Their tolerances
/// are others, so they do not give the same results.
enum SequencePathGeometry {

    static func distance(_ a: LayoutPoint, _ b: LayoutPoint) -> Float {
        let dx = a.x - b.x
        let dy = a.y - b.y
        return (dx * dx + dy * dy).squareRoot()
    }

    // MARK: Paths

    /// Distance from `point` to a path; 0 when the path is empty.
    static func distance(_ point: LayoutPoint, toPath path: [LayoutPoint]) -> Float {
        guard let first = path.first else { return 0 }
        if path.count == 1 { return distance(point, first) }
        var nearest = Float.infinity
        for index in 1..<path.count {
            nearest = Float.minimum(
                nearest, distance(point, toSegment: path[index - 1], path[index])
            )
        }
        return nearest
    }

    /// Distance between a path and an area: 0 when they touch, infinite when the path has
    /// no segment.
    static func gap(from path: [LayoutPoint], to rect: LayoutRect) -> Float {
        var nearest = Float.infinity
        for index in path.indices.dropFirst() {
            nearest = Float.minimum(
                nearest, distance(fromSegment: path[index - 1], path[index], to: rect)
            )
        }
        return nearest
    }

    /// Whether a segment of `path` touches `rect`.
    static func touches(_ path: [LayoutPoint], _ rect: LayoutRect) -> Bool {
        path.indices.dropFirst().contains {
            segmentTouches(path[$0 - 1], path[$0], rect)
        }
    }

    /// A direction of length 1.
    typealias Direction = LayoutPoint

    /// The point halfway along a path, and the direction of the path there.
    static func midpoint(of path: [LayoutPoint]) -> (point: LayoutPoint, direction: Direction) {
        guard let first = path.first, path.count >= 2 else {
            return (path.first ?? LayoutPoint(x: 0, y: 0), Direction(x: 1, y: 0))
        }
        let lengths = path.indices.dropFirst().map { distance(path[$0 - 1], path[$0]) }
        let total = lengths.reduce(0, +)
        if total <= Float.ulpOfOne { return (first, direction(from: first, to: path[1])) }

        let target = total * 0.5
        var passed: Float = 0
        for (index, length) in lengths.enumerated() {
            if passed + length >= target {
                let start = path[index]
                let end = path[index + 1]
                let t = LabelPlacement.clamp(
                    (target - passed) / Float.maximum(length, 1e-6), 0, 1
                )
                let point = LayoutPoint(
                    x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t
                )
                return (point, direction(from: start, to: end))
            }
            passed += length
        }
        let last = path[path.count - 1]
        return (last, direction(from: path[path.count - 2], to: last))
    }

    /// The direction from `a` to `b`; no direction when they are the same point.
    private static func direction(from a: LayoutPoint, to b: LayoutPoint) -> Direction {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let length = Float.maximum((dx * dx + dy * dy).squareRoot(), 1e-6)
        return Direction(x: dx / length, y: dy / length)
    }

    // MARK: Segments

    static func distance(
        _ point: LayoutPoint, toSegment a: LayoutPoint, _ b: LayoutPoint
    ) -> Float {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let squaredLength = dx * dx + dy * dy
        if squaredLength <= Float.ulpOfOne { return distance(point, a) }
        let t = LabelPlacement.clamp(
            ((point.x - a.x) * dx + (point.y - a.y) * dy) / squaredLength, 0, 1
        )
        return distance(point, LayoutPoint(x: a.x + dx * t, y: a.y + dy * t))
    }

    private static func distance(
        fromSegment a: LayoutPoint, _ b: LayoutPoint, to rect: LayoutRect
    ) -> Float {
        if segmentTouches(a, b, rect) { return 0 }
        let toEnds = Float.minimum(distance(a, to: rect), distance(b, to: rect))
        let corners = Corners(rect)
        return Float.minimum(
            Float.minimum(
                Float.minimum(toEnds, distance(corners.topLeft, toSegment: a, b)),
                Float.minimum(
                    distance(corners.topRight, toSegment: a, b),
                    distance(corners.bottomRight, toSegment: a, b)
                )
            ),
            distance(corners.bottomLeft, toSegment: a, b)
        )
    }

    private static func distance(_ point: LayoutPoint, to rect: LayoutRect) -> Float {
        func outside(_ value: Float, _ low: Float, _ high: Float) -> Float {
            if value < low { return low - value }
            if value > high { return value - high }
            return 0
        }
        let dx = outside(point.x, rect.x, rect.x + rect.width)
        let dy = outside(point.y, rect.y, rect.y + rect.height)
        return (dx * dx + dy * dy).squareRoot()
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

    // MARK: Crossings

    private static let tolerance: Float = 1e-6

    private static func segmentTouches(
        _ a: LayoutPoint, _ b: LayoutPoint, _ rect: LayoutRect
    ) -> Bool {
        if Float.maximum(a.x, b.x) < rect.x || Float.minimum(a.x, b.x) > rect.x + rect.width
            || Float.maximum(a.y, b.y) < rect.y
            || Float.minimum(a.y, b.y) > rect.y + rect.height {
            return false
        }
        if contains(rect, a) || contains(rect, b) { return true }
        let corners = Corners(rect)
        return segmentsCross(a, b, corners.topLeft, corners.topRight)
            || segmentsCross(a, b, corners.topRight, corners.bottomRight)
            || segmentsCross(a, b, corners.bottomRight, corners.bottomLeft)
            || segmentsCross(a, b, corners.bottomLeft, corners.topLeft)
    }

    private static func contains(_ rect: LayoutRect, _ point: LayoutPoint) -> Bool {
        point.x >= rect.x && point.x <= rect.x + rect.width
            && point.y >= rect.y && point.y <= rect.y + rect.height
    }

    private static func segmentsCross(
        _ a: LayoutPoint, _ b: LayoutPoint, _ c: LayoutPoint, _ d: LayoutPoint
    ) -> Bool {
        let o1 = side(of: c, a, b)
        let o2 = side(of: d, a, b)
        let o3 = side(of: a, c, d)
        let o4 = side(of: b, c, d)
        if abs(o1) < tolerance && isWithin(c, a, b) || abs(o2) < tolerance && isWithin(d, a, b)
            || abs(o3) < tolerance && isWithin(a, c, d)
            || abs(o4) < tolerance && isWithin(b, c, d) {
            return true
        }
        return (o1 > 0) != (o2 > 0) && (o3 > 0) != (o4 > 0)
    }

    /// Which side of the line through `a` and `b` the point lies on: the sign of the
    /// result; 0 on the line.
    private static func side(of point: LayoutPoint, _ a: LayoutPoint, _ b: LayoutPoint) -> Float {
        (b.x - a.x) * (point.y - a.y) - (b.y - a.y) * (point.x - a.x)
    }

    /// Whether `point` lies in the area that the segment spans.
    private static func isWithin(_ point: LayoutPoint, _ a: LayoutPoint, _ b: LayoutPoint) -> Bool {
        point.x >= Float.minimum(a.x, b.x) - tolerance
            && point.x <= Float.maximum(a.x, b.x) + tolerance
            && point.y >= Float.minimum(a.y, b.y) - tolerance
            && point.y <= Float.maximum(a.y, b.y) + tolerance
    }
}
