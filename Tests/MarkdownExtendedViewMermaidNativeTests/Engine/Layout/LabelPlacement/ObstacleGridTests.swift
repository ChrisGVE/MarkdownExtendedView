// ObstacleGridTests.swift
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
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// The behaviour of the grid that `LabelGeometryTests` does not cover.
final class ObstacleGridTests: XCTestCase {
    private func indices(in grid: LabelPlacement.ObstacleGrid, near rect: LayoutRect) -> [Int] {
        var indices: [Int] = []
        grid.forEachIndex(near: rect) { indices.append($0) }
        return indices
    }

    /// A rectangle over a million billion cells, as spacings of a million can produce
    /// in a large chart. Storing its cells would take all of the memory.
    func testARectangleCanBeHuge() {
        let huge = LayoutRect(-1e9, -1e9, 2e9, 2e9)
        let small = LayoutRect(100, 100, 10, 10)
        var grid = LabelPlacement.ObstacleGrid([small, huge])
        XCTAssertEqual(indices(in: grid, near: LayoutRect(105, 105, 1, 1)), [0, 1])
        XCTAssertEqual(indices(in: grid, near: LayoutRect(9e8, 9e8, 1, 1)), [1])
        XCTAssertEqual(indices(in: grid, near: LayoutRect(3e9, 0, 1, 1)), [])
        grid.append(LayoutRect(-1e20, 0, 2e20, 1e20))
        XCTAssertEqual(indices(in: grid, near: small), [0, 1, 2])
        // The search can be huge as well. The first cell that it shares with the small
        // rectangle comes after the first that it shares with the others.
        XCTAssertEqual(indices(in: grid, near: huge), [1, 2, 0])
    }

    /// Penalties are summed in the order of the grid, so it has to stay the same.
    func testTheOrderIsThatOfTheCells() {
        for seed in 0..<60 {
            var numbers = RepeatableNumbers(seed: seed)
            let scale: Float = numbers.pick([1, 1, 1e4, 1e11])
            func rect() -> LayoutRect {
                LayoutRect(
                    numbers.number(-300, 300, unit: 7) * scale, numbers.number(-300, 300, unit: 7) * scale,
                    numbers.number(-10, 150, unit: 5) * scale, numbers.number(0, 90, unit: 5) * scale
                )
            }
            let rects = (0..<numbers.pick([1, 10, 100])).map { _ in rect() }
            let grid = LabelPlacement.ObstacleGrid(cellSize: 20, rects)
            for _ in 0..<20 {
                let query = rect()
                XCTAssertEqual(indices(in: grid, near: query), expected(rects, near: query, cellSize: 20))
            }
        }
    }

    /// The indices of the rectangles that share a cell with `query`, ordered by the first
    /// such cell and then by index.
    private func expected(_ rects: [LayoutRect], near query: LayoutRect, cellSize: Float) -> [Int] {
        func cells(_ start: Float, _ length: Float) -> (first: Double, last: Double) {
            func cell(_ value: Float) -> Double {
                let cell = Double((value / cellSize).rounded(.down))
                return min(max(cell, Double(Int32.min)), Double(Int32.max))
            }
            return (cell(start), cell(start + length))
        }
        func shared(
            _ a: (first: Double, last: Double), _ b: (first: Double, last: Double)
        ) -> Double? {
            guard a.first <= a.last, b.first <= b.last else { return nil }
            let first = max(a.first, b.first)
            return first <= min(a.last, b.last) ? first : nil
        }
        let found = rects.enumerated().compactMap { index, rect -> (Double, Double, Int)? in
            guard let x = shared(cells(rect.x, rect.width), cells(query.x, query.width)),
                  let y = shared(cells(rect.y, rect.height), cells(query.y, query.height))
            else { return nil }
            return (x, y, index)
        }
        return found.sorted(by: <).map(\.2)
    }

    func testNothingIsReportedAfterAStop() {
        let grid = LabelPlacement.ObstacleGrid(
            (0..<50).map { LayoutRect(Float($0), 0, 10, 10) }
        )
        var reported = 0
        let isComplete = grid.forEachIndex(near: LayoutRect(0, 0, 60, 10), within: 0) { index in
            index == 40 ? .stop : .take
        } _: { _ in reported += 1 }
        XCTAssertFalse(isComplete)
        XCTAssertEqual(reported, 0)
    }

    /// More than fit into the part of the memory that the search uses first.
    func testManyRectanglesAreReportedInOrder() {
        let grid = LabelPlacement.ObstacleGrid(
            (0..<150).map { LayoutRect(Float(($0 * 37) % 150) * 60, 0, 10, 10) }
        )
        let found = indices(in: grid, near: LayoutRect(0, 0, 9000, 10))
        XCTAssertEqual(found.map { ($0 * 37) % 150 }, Array(0..<150))
    }

    func testAReplacedRectangleIsFoundAtItsNewPlaceOnly() {
        var grid = LabelPlacement.ObstacleGrid([LayoutRect(0, 0, 10, 10), LayoutRect(5, 5, 10, 10)])
        grid.replace(at: 0, with: LayoutRect(500, 500, 10, 10))
        XCTAssertEqual(indices(in: grid, near: LayoutRect(0, 0, 10, 10)), [1])
        XCTAssertEqual(indices(in: grid, near: LayoutRect(505, 505, 1, 1)), [0])
        XCTAssertEqual(grid.rects[0], LayoutRect(500, 500, 10, 10))
    }
}
