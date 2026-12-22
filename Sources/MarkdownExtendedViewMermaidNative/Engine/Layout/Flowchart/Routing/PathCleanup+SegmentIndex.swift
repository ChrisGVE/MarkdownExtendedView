// PathCleanup+SegmentIndex.swift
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

extension PathCleanup {
    /// Segments of routed paths, arranged so that those near a given segment are found
    /// without looking at the others.
    ///
    /// Counting crossings and overlaps here gives exactly the numbers of
    /// `Routing.edgeCrossings`, which compares every pair. Two facts make that
    /// possible:
    ///
    /// - A pair of segments counts for nothing when one of them is horizontal or
    ///   vertical and the rectangles around them are farther apart than `margin(for:)`.
    ///   Rounding does not change that: the difference between the ends of such a
    ///   segment is exactly 0 along one axis, so the side on which another point lies
    ///   is computed with the right sign, or as 0. For two slanted segments on almost
    ///   the same line the computed side is random, even far away from each other;
    ///   therefore these pairs are always compared.
    /// - A sum of overlaps does not change when a 0 is left out, as long as the other
    ///   terms are added in the original order.
    struct SegmentIndex {
        /// Beyond this size products of coordinates could overflow.
        private static let largestSize: Float = 1e15

        /// The way a segment runs, which decides where it is listed.
        private enum Course {
            case horizontal, vertical, slanted
            /// With coordinates too large to reason about, or not numbers at all.
            case irregular
        }

        /// By number; `nil` where a segment was removed.
        private var segments: [Routing.Segment?] = []
        private var horizontal = AlignedSegments()
        private var vertical = AlignedSegments()
        private var slanted: [Int] = []
        private var irregular: [Int] = []
        /// The largest size of a segment that is not irregular.
        private var reach: Float = 0

        // MARK: Contents

        /// The number that the next appended segment gets.
        var endIndex: Int { segments.count }

        /// Add the segments of `path`, numbered in ascending order.
        mutating func append(_ path: [LayoutPoint]) {
            for segment in Routing.PathSegments(path) {
                segments.append(nil)
                insert(segment, at: segments.count - 1)
            }
        }

        /// Give the segments of `path` the numbers from `start` on, which must be free.
        mutating func insert(_ path: [LayoutPoint], at start: Int) {
            for (offset, segment) in Routing.PathSegments(path).enumerated() {
                insert(segment, at: start + offset)
            }
        }

        private mutating func insert(_ segment: Routing.Segment, at index: Int) {
            segments[index] = segment
            let course = Self.course(of: segment)
            if course != .irregular { reach = Float.maximum(reach, Self.size(of: segment)) }
            switch course {
            case .horizontal:
                horizontal.insert(index, at: segment.start.y, from: segment.start.x, to: segment.end.x)
            case .vertical:
                vertical.insert(index, at: segment.start.x, from: segment.start.y, to: segment.end.y)
            case .slanted: slanted.append(index)
            case .irregular: irregular.append(index)
            }
        }

        mutating func remove(_ range: Range<Int>) {
            for index in range {
                guard let segment = segments[index] else { continue }
                segments[index] = nil
                switch Self.course(of: segment) {
                case .horizontal: horizontal.remove(index, at: segment.start.y)
                case .vertical: vertical.remove(index, at: segment.start.x)
                case .slanted: slanted.removeAll { $0 == index }
                case .irregular: irregular.removeAll { $0 == index }
                }
            }
        }

        private static func course(of segment: Routing.Segment) -> Course {
            // Written so that it is also true for a coordinate that is not a number.
            if !(size(of: segment) <= largestSize) { return .irregular }
            if segment.start.y == segment.end.y { return .horizontal }
            return segment.start.x == segment.end.x ? .vertical : .slanted
        }

        /// A number that no coordinate of `segment` exceeds.
        private static func size(of segment: Routing.Segment) -> Float {
            abs(segment.start.x) + abs(segment.start.y) + abs(segment.end.x) + abs(segment.end.y)
        }

        // MARK: Conflicts

        /// Number of crossings of `segment` with the others. Segments that share an end
        /// point with it do not count. Counting stops at the first crossing above `limit`.
        func crossings(of segment: Routing.Segment, stoppingAbove limit: Int = .max) -> Int {
            var count = 0
            visit(near: segment, includingPerpendicular: true) { _, other in
                if !Routing.shareEndPoint(segment, other)
                    && Routing.segmentsIntersect(segment.start, segment.end, other.start, other.end) {
                    count += 1
                }
                return count <= limit
            }
            return count
        }

        /// The lengths over which `segment` runs on top of others, in the order of their
        /// numbers and without those that are 0.
        func overlaps(of segment: Routing.Segment, skippingSharedEnds: Bool) -> [Float] {
            var found: [(index: Int, length: Float)] = []
            visit(near: segment, includingPerpendicular: false) { index, other in
                if skippingSharedEnds && Routing.shareEndPoint(segment, other) { return true }
                let length = Routing.collinearOverlapLength(
                    segment.start, segment.end, other.start, other.end
                )
                if length != 0 { found.append((index, length)) }
                return true
            }
            if found.count > 1 { found.sort { $0.index < $1.index } }
            return found.map(\.length)
        }

        /// How far apart two segments have to be to be left out, at least.
        ///
        /// The fixed part covers the tolerances of the comparisons, of which the largest
        /// allows a distance of a thousandth. The other part covers rounding, which moves
        /// a computed position by about a millionth of the largest coordinate.
        private func margin(for segment: Routing.Segment) -> Float {
            0.01 + 1e-5 * Float.maximum(reach, Self.size(of: segment))
        }

        /// Call `body` with every segment that could conflict with `segment`, in no
        /// particular order, until it returns `false`.
        ///
        /// A horizontal and a vertical segment have no length in common, so where only
        /// overlaps count, the vertical ones can be left out for a horizontal one and
        /// the other way round.
        @inline(__always)
        private func visit(
            near segment: Routing.Segment, includingPerpendicular: Bool,
            _ body: (Int, Routing.Segment) -> Bool
        ) {
            let course = Self.course(of: segment)
            if course == .irregular {
                for (index, other) in segments.enumerated() {
                    if let other, !body(index, other) { return }
                }
                return
            }
            let area = Area(around: segment, margin: margin(for: segment))
            if includingPerpendicular || course != .vertical {
                for slot in horizontal.slots(from: area.minY, to: area.maxY)
                where horizontal.reaches(slot, from: area.minX, to: area.maxX) {
                    let index = horizontal.indices[slot]
                    if let other = segments[index], !body(index, other) { return }
                }
            }
            if includingPerpendicular || course != .horizontal {
                for slot in vertical.slots(from: area.minX, to: area.maxX)
                where vertical.reaches(slot, from: area.minY, to: area.maxY) {
                    let index = vertical.indices[slot]
                    if let other = segments[index], !body(index, other) { return }
                }
            }
            for index in slanted {
                guard let other = segments[index], course == .slanted || area.touches(other) else { continue }
                if !body(index, other) { return }
            }
            for index in irregular {
                if let other = segments[index], !body(index, other) { return }
            }
        }
    }

    /// The rectangle around a segment.
    typealias Area = RectIndex.Area

    /// Horizontal segments sorted by `y`, or vertical ones sorted by `x`.
    private struct AlignedSegments {
        private var positions: [Float] = []
        private var lows: [Float] = []
        private var highs: [Float] = []
        private(set) var indices: [Int] = []

        mutating func insert(_ index: Int, at position: Float, from start: Float, to end: Float) {
            let slot = firstSlot { $0 > position }
            positions.insert(position, at: slot)
            lows.insert(Float.minimum(start, end), at: slot)
            highs.insert(Float.maximum(start, end), at: slot)
            indices.insert(index, at: slot)
        }

        mutating func remove(_ index: Int, at position: Float) {
            var slot = firstSlot { $0 >= position }
            while slot < indices.count && indices[slot] != index { slot += 1 }
            guard slot < indices.count else { return }
            positions.remove(at: slot)
            lows.remove(at: slot)
            highs.remove(at: slot)
            indices.remove(at: slot)
        }

        /// The places in the list of the segments at positions from `low` to `high`, which
        /// must not be smaller.
        func slots(from low: Float, to high: Float) -> Range<Int> {
            firstSlot { $0 >= low }..<firstSlot { $0 > high }
        }

        /// Whether the segment at `slot` has a part between `low` and `high`.
        @inline(__always)
        func reaches(_ slot: Int, from low: Float, to high: Float) -> Bool {
            lows[slot] <= high && highs[slot] >= low
        }

        /// The first place for which `isPast` holds, which it must do for all that follow.
        @inline(__always)
        private func firstSlot(where isPast: (Float) -> Bool) -> Int {
            var low = 0
            var high = positions.count
            while low < high {
                let middle = low + (high - low) / 2
                if isPast(positions[middle]) { high = middle } else { low = middle + 1 }
            }
            return low
        }
    }
}

extension RectIndex.Area {
    /// The area within `margin` of the rectangle around `segment`.
    init(around segment: Routing.Segment, margin: Float = 0) {
        self.init(
            minX: Float.minimum(segment.start.x, segment.end.x) - margin,
            maxX: Float.maximum(segment.start.x, segment.end.x) + margin,
            minY: Float.minimum(segment.start.y, segment.end.y) - margin,
            maxY: Float.maximum(segment.start.y, segment.end.y) + margin
        )
    }

    func touches(_ segment: Routing.Segment) -> Bool {
        let other = RectIndex.Area(around: segment)
        return other.minX <= maxX && other.maxX >= minX && other.minY <= maxY && other.maxY >= minY
    }
}
