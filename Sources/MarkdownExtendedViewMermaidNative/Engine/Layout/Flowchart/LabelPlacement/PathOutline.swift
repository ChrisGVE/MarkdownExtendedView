// PathOutline.swift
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

extension LabelPlacement {
    /// A path prepared for many questions about distances from it.
    ///
    /// Of a long path only a few segments can be the nearest to a place. The rectangles
    /// around the segments tell which, and the exact distances are computed for those
    /// alone. A segment is only left out when another one is nearer by a margin that is
    /// far above any rounding, so the answers are the same as over all segments.
    struct PathOutline {
        /// The rectangle around a segment.
        private struct Box {
            var minX: Float
            var maxX: Float
            var minY: Float
            var maxY: Float
            var start: LayoutPoint
            /// Whether the segment is horizontal or vertical and so fills its box.
            var isAligned: Bool

            init(_ a: LayoutPoint, _ b: LayoutPoint) {
                minX = Float.minimum(a.x, b.x)
                maxX = Float.maximum(a.x, b.x)
                minY = Float.minimum(a.y, b.y)
                maxY = Float.maximum(a.y, b.y)
                start = a
                isAligned = a.x == b.x || a.y == b.y
            }
        }

        let points: [LayoutPoint]
        /// The length of the path.
        let length: Float
        /// For each segment, the length of the path before it.
        private let lengthsBefore: [Float]
        /// Empty when segments are never left out.
        private let boxes: [Box]
        /// No coordinate exceeds this number, unless `boxes` is empty.
        private let reach: Float

        init(_ points: [LayoutPoint]) {
            self.points = points
            length = polylinePathLength(points)
            var lengthsBefore: [Float] = []
            var boxes: [Box] = []
            var lengthBefore: Float = 0
            var reach: Float = 0
            var isUsable = true
            for index in points.indices.dropLast() {
                let (a, b) = (points[index], points[index + 1])
                let dx = b.x - a.x
                let dy = b.y - a.y
                lengthsBefore.append(lengthBefore)
                let segmentLength = (dx * dx + dy * dy).squareRoot()
                if !(segmentLength <= 1e-6) { lengthBefore += segmentLength }
                boxes.append(Box(a, b))
                let size = abs(a.x) + abs(a.y) + abs(b.x) + abs(b.y)
                // Also false for a coordinate that is not a number.
                isUsable = isUsable && size <= largestReach
                reach = Float.maximum(reach, size)
            }
            self.lengthsBefore = lengthsBefore
            self.reach = reach
            let isLong = (2...SegmentSelection.maxCount).contains(boxes.count)
            self.boxes = isUsable && isLong ? boxes : []
        }

        /// The segments that can be the nearest to `rect`.
        private func segments(nearestTo rect: LayoutRect) -> SegmentSelection {
            let size = abs(rect.x) + abs(rect.y) + rect.width + rect.height
            guard !boxes.isEmpty, rect.width >= 0, rect.height >= 0, size <= largestReach else {
                return SegmentSelection(allOf: max(points.count - 1, 0))
            }
            let right = rect.x + rect.width
            let bottom = rect.y + rect.height
            func squaredGap(_ minX: Float, _ maxX: Float, _ minY: Float, _ maxY: Float) -> Float {
                let dx = Swift.max(minX - right, rect.x - maxX, 0)
                let dy = Swift.max(minY - bottom, rect.y - maxY, 0)
                return dx * dx + dy * dy
            }
            // The distance to a box is the least that the distance to its segment can be,
            // and the distance to a point of the segment the most.
            var bound = Float.infinity
            for box in boxes {
                let gap = box.isAligned
                    ? squaredGap(box.minX, box.maxX, box.minY, box.maxY)
                    : squaredGap(box.start.x, box.start.x, box.start.y, box.start.y)
                bound = Swift.min(bound, gap)
            }
            // The fixed part covers segments too short to have a direction, which some of
            // the questions leave out: there can be 64 of up to a thousandth in a row.
            let limit = bound.squareRoot() + 0.1 + 1e-5 * (reach + size)
            var selection = SegmentSelection()
            for (index, box) in boxes.enumerated()
            where squaredGap(box.minX, box.maxX, box.minY, box.maxY) <= limit * limit {
                selection.insert(index)
            }
            return selection
        }

        private func segments(nearestTo point: LayoutPoint) -> SegmentSelection {
            segments(nearestTo: LayoutRect(x: point.x, y: point.y, width: 0, height: 0))
        }

        // MARK: Distances

        /// Distance from `point` to the nearest segment; 0 for a path without segments.
        func distance(to point: LayoutPoint) -> Float {
            if points.count < 2 { return 0 }
            var best = Float.infinity
            for index in segments(nearestTo: point) {
                let distance = pointSegmentDistance(point, points[index], points[index + 1])
                if distance < best { best = distance }
            }
            return best.isFinite ? best : 0
        }

        /// Distance from `rect` to the nearest segment; infinite for a path without
        /// segments.
        func distance(to rect: LayoutRect) -> Float {
            if points.count < 2 { return .infinity }
            var best = Float.infinity
            for index in segments(nearestTo: rect) {
                let distance = segmentRectDistance(points[index], points[index + 1], rect)
                if distance < best { best = distance }
                if best <= 0 { break }
            }
            return best
        }

        // MARK: Positions

        /// Unit vector along the segment nearest to `center`.
        func nearestTangent(to center: LayoutPoint) -> LayoutPoint? {
            nearestAnchor(to: center).map { LayoutPoint(x: $0.directionX, y: $0.directionY) }
        }

        /// The point of the path nearest to `point`.
        func nearestAnchor(to point: LayoutPoint) -> PathAnchor? {
            var bestSquaredDistance = Float.infinity
            var best: PathAnchor?
            for index in segments(nearestTo: point) {
                let start = points[index]
                let dx = points[index + 1].x - start.x
                let dy = points[index + 1].y - start.y
                let squaredLength = dx * dx + dy * dy
                if squaredLength <= 1e-6 { continue }
                let projection = (point.x - start.x) * dx + (point.y - start.y) * dy
                let t = clamp(projection / squaredLength, 0, 1)
                let nearestX = start.x + dx * t
                let nearestY = start.y + dy * t
                let offX = point.x - nearestX
                let offY = point.y - nearestY
                let squaredDistance = offX * offX + offY * offY
                if squaredDistance < bestSquaredDistance {
                    bestSquaredDistance = squaredDistance
                    let length = Float.maximum(squaredLength.squareRoot(), 1e-3)
                    best = PathAnchor(
                        x: nearestX, y: nearestY, directionX: dx / length, directionY: dy / length
                    )
                }
            }
            return best
        }

        /// The pose of `center`, or `nil` for a path without length.
        func pose(of center: LayoutPoint) -> PathPose? {
            if points.count < 2 || length <= 1e-6 { return nil }
            var bestSquaredDistance = Float.infinity
            var bestPoint = center
            var bestT: Float = 0
            var bestPrefix: Float = 0
            var bestLength: Float = 1
            var bestDirection = LayoutPoint(x: 1, y: 0)
            for index in segments(nearestTo: center) {
                let start = points[index]
                let dx = points[index + 1].x - start.x
                let dy = points[index + 1].y - start.y
                let length = (dx * dx + dy * dy).squareRoot()
                if length <= 1e-6 { continue }
                let projection = (center.x - start.x) * dx + (center.y - start.y) * dy
                let t = clamp(projection / (length * length), 0, 1)
                let point = LayoutPoint(x: start.x + dx * t, y: start.y + dy * t)
                let offX = center.x - point.x
                let offY = center.y - point.y
                let squaredDistance = offX * offX + offY * offY
                if squaredDistance < bestSquaredDistance {
                    bestSquaredDistance = squaredDistance
                    bestPoint = point
                    bestT = t
                    bestPrefix = lengthsBefore[index]
                    bestLength = length
                    bestDirection = LayoutPoint(x: dx / length, y: dy / length)
                }
            }

            let along = clamp((bestPrefix + bestT * bestLength) / length, 0, 1)
            let normalX = -bestDirection.y
            let normalY = bestDirection.x
            let signedDistance =
                (center.x - bestPoint.x) * normalX + (center.y - bestPoint.y) * normalY
            return PathPose(along: along, signedDistance: signedDistance)
        }
    }

    /// Some of the segments of a path, in ascending order.
    struct SegmentSelection: Sequence, IteratorProtocol {
        /// The most segments of a path of which some can be left out.
        static let maxCount = 64

        /// One bit for each of the first 64 segments.
        private var bits: UInt64 = 0
        /// The segments after those.
        private var rest = 0..<0

        init() {}

        init(allOf count: Int) {
            bits = count >= Self.maxCount ? .max : (1 << UInt64(count)) - 1
            if count > Self.maxCount { rest = Self.maxCount..<count }
        }

        mutating func insert(_ index: Int) {
            bits |= 1 << UInt64(index)
        }

        mutating func next() -> Int? {
            if bits != 0 {
                defer { bits &= bits - 1 }
                return bits.trailingZeroBitCount
            }
            return rest.popFirst()
        }
    }
}
