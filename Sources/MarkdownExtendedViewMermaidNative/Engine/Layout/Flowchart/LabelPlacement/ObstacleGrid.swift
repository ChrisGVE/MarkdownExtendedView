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
    /// The plane is divided into square cells, and each cell knows the rectangles
    /// that reach into it.
    struct ObstacleGrid {
        private struct Cell: Hashable {
            var x: Int
            var y: Int
        }

        /// The cells a rectangle reaches into, ends included.
        private struct CellRange {
            var minX: Int
            var minY: Int
            var maxX: Int
            var maxY: Int

            var isEmpty: Bool { minX > maxX || minY > maxY }
        }

        private(set) var rects: [LayoutRect] = []
        private let cellSize: Float
        private var ranges: [CellRange] = []
        /// Indices into `rects`, in ascending order.
        private var cells: [Cell: [Int]] = [:]

        init(cellSize: Float = 48, _ rects: [LayoutRect] = []) {
            self.cellSize = Float.maximum(cellSize, 16)
            self.rects.reserveCapacity(rects.count)
            ranges.reserveCapacity(rects.count)
            for rect in rects { append(rect) }
        }

        mutating func append(_ rect: LayoutRect) {
            let index = rects.count
            let range = cellRange(of: rect)
            rects.append(rect)
            ranges.append(range)
            if range.isEmpty { return }
            for x in range.minX...range.maxX {
                for y in range.minY...range.maxY {
                    cells[Cell(x: x, y: y), default: []].append(index)
                }
            }
        }

        /// Call `body` once with the index of each rectangle that shares a cell with
        /// `rect`: cell by cell, and in ascending order within a cell. Penalties are
        /// summed in this order, so it decides how the sums round.
        @inline(__always)
        func forEachIndex(near rect: LayoutRect, _ body: (Int) -> Void) {
            let query = cellRange(of: rect)
            if query.isEmpty { return }
            for x in query.minX...query.maxX {
                for y in query.minY...query.maxY {
                    guard let indices = cells[Cell(x: x, y: y)] else { continue }
                    for index in indices {
                        // A rectangle in several of the cells is reported in the
                        // first of them only.
                        let range = ranges[index]
                        guard x == max(query.minX, range.minX), y == max(query.minY, range.minY)
                        else { continue }
                        body(index)
                    }
                }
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
