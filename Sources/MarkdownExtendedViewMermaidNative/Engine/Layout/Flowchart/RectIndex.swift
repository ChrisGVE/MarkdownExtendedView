// RectIndex.swift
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

/// A list of rectangles that finds those near a place without looking at the others.
///
/// The area that the rectangles cover is divided into rows and into columns. For each
/// row and each column there is a set of the rectangles that reach into it, one bit for
/// each. A rectangle near a place is in a set of one of the rows and in a set of one of
/// the columns there. This finds some that are not near as well, so the caller has to
/// compare the rectangles found.
///
/// They are always found in ascending order of their indices. Sums over them therefore
/// round as sums over the whole list do, as long as those left out would have added 0.
struct RectIndex {
    /// The sides of a rectangle.
    struct Area {
        var minX: Float
        var maxX: Float
        var minY: Float
        var maxY: Float
    }

    private(set) var rects: [LayoutRect] = []
    private var rows: Lanes
    private var columns: Lanes

    init(_ rects: [LayoutRect]) {
        let areas = rects.filter(Self.isRegular).map(Area.init)
        rows = Lanes(covering: areas.map { ($0.minY, $0.maxY) })
        columns = Lanes(covering: areas.map { ($0.minX, $0.maxX) })
        self.rects.reserveCapacity(rects.count)
        for rect in rects { append(rect) }
    }

    mutating func append(_ rect: LayoutRect) {
        rects.append(rect)
        mark(rects.count - 1, as: true)
    }

    mutating func replace(at index: Int, with rect: LayoutRect) {
        mark(index, as: false)
        rects[index] = rect
        mark(index, as: true)
    }

    private mutating func mark(_ index: Int, as isPresent: Bool) {
        let area = Area(rects[index])
        if Self.isRegular(rects[index]) {
            rows.mark(index, as: isPresent, in: rows.span(from: area.minY, to: area.maxY))
            columns.mark(index, as: isPresent, in: columns.span(from: area.minX, to: area.maxX))
        } else {
            rows.mark(index, as: isPresent, in: rows.all)
            columns.mark(index, as: isPresent, in: columns.all)
        }
    }

    /// Whether conclusions from the sides of `rect` are safe: they are numbers, in the
    /// usual order and not huge. A rectangle for which this is not true is found everywhere.
    private static func isRegular(_ rect: LayoutRect) -> Bool {
        rect.width >= 0 && rect.height >= 0
            && abs(rect.x) + abs(rect.y) + rect.width + rect.height <= 1e9
    }

    // MARK: Search

    /// Call `body` with the index of every rectangle that touches `area`, and of some
    /// that do not, until it returns `false`.
    @inline(__always)
    func visit(near area: Area, _ body: (Int) -> Bool) {
        let isRegular = area.minX.isFinite && area.maxX.isFinite
            && area.minY.isFinite && area.maxY.isFinite
            && area.minX <= area.maxX && area.minY <= area.maxY
        let rowSpan = isRegular ? rows.span(from: area.minY, to: area.maxY) : rows.all
        let columnSpan = isRegular ? columns.span(from: area.minX, to: area.maxX) : columns.all
        for word in 0..<rows.wordCount {
            var found = rows.members(of: rowSpan, word: word)
            if found == 0 { continue }
            found &= columns.members(of: columnSpan, word: word)
            while found != 0 {
                if !body(word * 64 + found.trailingZeroBitCount) { return }
                found &= found - 1
            }
        }
    }

    /// Call `body` with the index of every rectangle no farther than `distance` from
    /// `rect` along both axes, and of some that are.
    @inline(__always)
    func forEach(near rect: LayoutRect, within distance: Float = 0, _ body: (Int) -> Void) {
        visit(near: Area(rect, margin: distance)) { index in
            body(index)
            return true
        }
    }

    // MARK: Lanes

    /// The rows or the columns.
    private struct Lanes {
        private static let smallestSize: Float = 32
        private static let maxCount = 256

        private let count: Int
        private let start: Float
        private let size: Float
        /// One bit for each lane and rectangle: first the word with the rectangles 0 to 63
        /// for every lane, then that with the next 64 for every lane, and so on.
        private var words: [UInt64] = []
        private(set) var wordCount = 0

        init(covering spans: [(low: Float, high: Float)]) {
            let low = spans.reduce(Float.infinity) { Float.minimum($0, $1.low) }
            let high = spans.reduce(-Float.infinity) { Float.maximum($0, $1.high) }
            let extent = high > low ? high - low : 0
            count = Int(Float.minimum(extent / Self.smallestSize, Float(Self.maxCount - 1))) + 1
            start = extent > 0 ? low : 0
            size = Float.maximum(extent / Float(count), Self.smallestSize)
        }

        var all: ClosedRange<Int> { 0...(count - 1) }

        /// The lanes between two finite positions.
        @inline(__always)
        func span(from low: Float, to high: Float) -> ClosedRange<Int> {
            lane(at: low)...lane(at: high)
        }

        /// The number never decreases as the position grows, so two rectangles that touch
        /// have a lane in common, even outside the covered area.
        @inline(__always)
        private func lane(at position: Float) -> Int {
            let lane = (position - start) / size
            if !(lane > 0) { return 0 }
            return lane >= Float(count) ? count - 1 : Int(lane)
        }

        mutating func mark(_ index: Int, as isPresent: Bool, in span: ClosedRange<Int>) {
            let word = index / 64
            while wordCount <= word {
                words.append(contentsOf: repeatElement(0, count: count))
                wordCount += 1
            }
            let bit: UInt64 = 1 << UInt64(index % 64)
            for lane in span {
                if isPresent {
                    words[word * count + lane] |= bit
                } else {
                    words[word * count + lane] &= ~bit
                }
            }
        }

        /// Those of the 64 rectangles of `word` that reach into one of the lanes.
        @inline(__always)
        func members(of span: ClosedRange<Int>, word: Int) -> UInt64 {
            var members: UInt64 = 0
            for lane in span { members |= words[word * count + lane] }
            return members
        }
    }
}

extension RectIndex: ExpressibleByArrayLiteral {
    init(arrayLiteral rects: LayoutRect...) {
        self.init(rects)
    }
}

extension RectIndex.Area {
    init(_ rect: LayoutRect) {
        self.init(minX: rect.x, maxX: rect.x + rect.width, minY: rect.y, maxY: rect.y + rect.height)
    }

    /// The area within `distance` of `rect`, and a little more, so that rounding cannot
    /// leave anything out.
    init(_ rect: LayoutRect, margin distance: Float) {
        self.init(rect)
        guard distance > 0 else { return }
        let margin = distance + 0.01
            + 1e-5 * (abs(rect.x) + abs(rect.y) + abs(rect.width) + abs(rect.height))
        minX -= margin
        maxX += margin
        minY -= margin
        maxY += margin
    }
}
