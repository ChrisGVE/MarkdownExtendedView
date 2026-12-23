// ObstacleGrid.swift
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
    /// A list of rectangles that finds those near a given one quickly.
    ///
    /// The plane is divided into square cells, and two rectangles are near each other
    /// when they reach into the same cell. The cells are only counted, never stored: a
    /// rectangle can be larger than any number of cells that fits into the memory.
    struct ObstacleGrid {
        /// What to do with a rectangle that was found.
        enum Choice {
            case take, skip
            /// End the search and forget those already taken.
            case stop
        }

        /// The cells a rectangle reaches into, ends included.
        private struct CellRange {
            var minX: Int
            var minY: Int
            var maxX: Int
            var maxY: Int

            var isEmpty: Bool { minX > maxX || minY > maxY }

            /// The first cell that is in both ranges, or `nil`. The cells are ordered by
            /// column, then by row.
            @inline(__always)
            func firstCell(sharedWith other: CellRange) -> (x: Int, y: Int)? {
                let x = max(minX, other.minX)
                let y = max(minY, other.minY)
                return x <= min(maxX, other.maxX) && y <= min(maxY, other.maxY) ? (x, y) : nil
            }
        }

        private struct Hit {
            var cell: (x: Int, y: Int)
            var index: Int

            func isBefore(_ other: Hit) -> Bool {
                if cell.x != other.cell.x { return cell.x < other.cell.x }
                return cell.y != other.cell.y ? cell.y < other.cell.y : index < other.index
            }
        }

        private var list: RectIndex
        private let cellSize: Float
        private var ranges: [CellRange] = []

        var rects: [LayoutRect] { list.rects }

        init(cellSize: Float = 48, _ rects: [LayoutRect] = []) {
            self.cellSize = Float.maximum(cellSize, 16)
            list = RectIndex(rects)
            ranges = rects.map(cellRange)
        }

        mutating func append(_ rect: LayoutRect) {
            list.append(rect)
            ranges.append(cellRange(of: rect))
        }

        mutating func replace(at index: Int, with rect: LayoutRect) {
            list.replace(at: index, with: rect)
            ranges[index] = cellRange(of: rect)
        }

        /// Call `body` once with the index of each rectangle that shares a cell with
        /// `rect`: cell by cell, and in ascending order within a cell. Penalties are
        /// summed in this order, so it decides how the sums round.
        func forEachIndex(near rect: LayoutRect, _ body: (Int) -> Void) {
            forEachIndex(near: rect, within: cellSize, choose: { _ in .take }, body)
        }

        /// The same for those rectangles that are no farther than `distance` along both
        /// axes and that `choose` takes. It is asked before `body` is called for the first
        /// time, in ascending order, and also about others. When it stops the search,
        /// `body` is not called at all, and the result is `false`.
        @inline(__always) @discardableResult
        func forEachIndex(
            near rect: LayoutRect, within distance: Float, choose: (Int) -> Choice,
            _ body: (Int) -> Void
        ) -> Bool {
            let query = cellRange(of: rect)
            if query.isEmpty { return true }
            // There are seldom many, and an array for each search would take most of the time.
            return withUnsafeTemporaryAllocation(of: Hit.self, capacity: 32) { few in
                var count = 0
                var many: [Hit] = []
                var isComplete = true
                list.visit(near: RectIndex.Area(rect, margin: distance)) { index in
                    guard let cell = ranges[index].firstCell(sharedWith: query) else { return true }
                    switch choose(index) {
                    case .skip: return true
                    case .stop:
                        isComplete = false
                        return false
                    case .take:
                        if count == few.count {
                            many.append(contentsOf: few)
                            count = 0
                        }
                        few[count] = Hit(cell: cell, index: index)
                        count += 1
                        return true
                    }
                }
                if !isComplete { return false }
                if many.isEmpty {
                    var found = few[..<count]
                    if count > 1 { found.sort { $0.isBefore($1) } }
                    for hit in found { body(hit.index) }
                } else {
                    many.append(contentsOf: few[..<count])
                    many.sort { $0.isBefore($1) }
                    for hit in many { body(hit.index) }
                }
                return true
            }
        }

        private func cellRange(of rect: LayoutRect) -> CellRange {
            CellRange(
                minX: cellCoordinate(rect.x),
                minY: cellCoordinate(rect.y),
                maxX: cellCoordinate(rect.x + rect.width),
                maxY: cellCoordinate(rect.y + rect.height)
            )
        }

        /// Cell coordinates are limited to 32 bits; NaN counts as 0.
        private func cellCoordinate(_ value: Float) -> Int {
            let cell = (value / cellSize).rounded(.down)
            if cell.isNaN { return 0 }
            if cell <= -2_147_483_648 { return Int(Int32.min) }
            if cell >= 2_147_483_648 { return Int(Int32.max) }
            return Int(cell)
        }
    }
}
