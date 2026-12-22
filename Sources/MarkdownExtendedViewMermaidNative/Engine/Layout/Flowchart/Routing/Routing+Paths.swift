// Routing+Paths.swift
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
/// Measures and edits of a whole path.
extension Routing {
    /// Coordinates beyond this are the result of a failed layout.
    private static let largestCoordinate: Float = 100_000
    /// Distance from a path within which a point counts as being on it.
    private static let viaTolerance: Float = 0.6

    /// Whether every coordinate of `points` is a number of usable size.
    static func pathCoordinatesAreReasonable(_ points: [LayoutPoint]) -> Bool {
        points.allSatisfy { abs($0.x) <= largestCoordinate && abs($0.y) <= largestCoordinate }
    }

    static func pathLength(_ points: [LayoutPoint]) -> Float {
        var length: Float = 0
        for segment in PathSegments(points) {
            length += self.length(of: segment)
        }
        return length
    }

    static func length(of segment: Segment) -> Float {
        let dx = segment.end.x - segment.start.x
        let dy = segment.end.y - segment.start.y
        return (dx * dx + dy * dy).squareRoot()
    }

    /// Number of points at which the path changes direction.
    static func pathBendCount(_ points: [LayoutPoint]) -> Int {
        guard points.count >= 3 else { return 0 }
        var bends = 0
        for index in 1..<(points.count - 1) {
            let dx1 = points[index].x - points[index - 1].x
            let dy1 = points[index].y - points[index - 1].y
            let dx2 = points[index + 1].x - points[index].x
            let dy2 = points[index + 1].y - points[index].y
            if (abs(dx1) <= 1e-4 && abs(dy1) <= 1e-4) || (abs(dx2) <= 1e-4 && abs(dy2) <= 1e-4) { continue }
            if abs(dx1 * dy2 - dy1 * dx2) > 1e-4 { bends += 1 }
        }
        return bends
    }

    /// The point reached after the part `progress` (0 to 1) of the path's length, or
    /// `nil` for a path of fewer than two points.
    static func pathPoint(of points: [LayoutPoint], atProgress progress: Float) -> LayoutPoint? {
        guard points.count >= 2 else { return nil }
        let total = pathLength(points)
        if !total.isFinite || total <= 1e-6 { return points[0] }
        var remaining = total * clamp(progress, from: 0, to: 1)
        for segment in PathSegments(points) {
            let length = self.length(of: segment)
            if length <= 1e-6 { continue }
            if remaining <= length {
                let t = remaining / length
                return LayoutPoint(
                    x: segment.start.x + (segment.end.x - segment.start.x) * t,
                    y: segment.start.y + (segment.end.y - segment.start.y) * t
                )
            }
            remaining -= length
        }
        return points.last
    }

    /// Where the label of an edge belongs: half way along its path, which need not be
    /// the middle of the longest segment.
    static func edgeLabelAnchor(of points: [LayoutPoint]) -> LayoutPoint? {
        pathPoint(of: points, atProgress: 0.5)
    }

    /// Remove repeated points, and points in the middle of a horizontal or vertical
    /// run.
    ///
    /// The second and the second last point stay unless they repeat their
    /// predecessor. So does a point at which the path turns back on itself: a route
    /// through the place reserved for its label may need it.
    static func compressPath(_ points: [LayoutPoint]) -> [LayoutPoint] {
        guard points.count > 2 else { return points }
        var result: [LayoutPoint] = []
        result.reserveCapacity(points.count)
        var previous = points[0]
        result.append(previous)
        for index in 1..<(points.count - 1) {
            let current = points[index]
            let dx1 = current.x - previous.x
            let dy1 = current.y - previous.y
            if abs(dx1) <= 1e-4 && abs(dy1) <= 1e-4 { continue }
            if index > 1 && index < points.count - 2 {
                let dx2 = points[index + 1].x - current.x
                let dy2 = points[index + 1].y - current.y
                let isStraight = (abs(dx1) <= 1e-4 && abs(dx2) <= 1e-4) || (abs(dy1) <= 1e-4 && abs(dy2) <= 1e-4)
                if isStraight && dx1 * dx2 + dy1 * dy2 >= 0 { continue }
            }
            result.append(current)
            previous = current
        }
        let last = points[points.count - 1]
        if abs(last.x - previous.x) > 1e-4 || abs(last.y - previous.y) > 1e-4 {
            result.append(last)
        }
        return result
    }

    /// Make the path pass through `via`, the centre of its label, unless it already
    /// does.
    ///
    /// The point goes into the segment where it adds the least length, but not when
    /// it would come within 2 units of one of the segment's ends.
    static func insertLabelViaPoint(_ via: LayoutPoint, into points: inout [LayoutPoint]) {
        if points.count < 2 || polylineDistance(points: points, to: via) <= viaTolerance { return }
        var best: (index: Int, before: Float, after: Float)?
        var bestDetour = Float.infinity
        for (index, segment) in PathSegments(points).enumerated() {
            let length = self.length(of: segment)
            if length <= 1e-4 { continue }
            let before = self.length(of: Segment(start: segment.start, end: via))
            let after = self.length(of: Segment(start: segment.end, end: via))
            let detour = Float.maximum(before + after - length, 0)
            if detour < bestDetour {
                bestDetour = detour
                best = (index + 1, before, after)
            }
        }
        guard let best else {
            points.insert(via, at: points.count / 2)
            return
        }
        if best.before > 2 && best.after > 2 { points.insert(via, at: best.index) }
    }
}
