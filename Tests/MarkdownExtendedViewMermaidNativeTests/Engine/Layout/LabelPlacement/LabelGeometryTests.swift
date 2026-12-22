// LabelGeometryTests.swift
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

/// The geometry tests of the Rust module `label_placement`.
final class LabelGeometryTests: XCTestCase {
    private let picture = LabelPlacement.Bounds(width: 100, height: 100)

    func testOverlapAreaOfSeparateRectangles() {
        XCTAssertEqual(
            LabelPlacement.overlapArea(LayoutRect(0, 0, 10, 10), LayoutRect(20, 20, 10, 10)), 0
        )
    }

    func testOverlapAreaOfPartlyCoveredRectangles() {
        XCTAssertEqual(
            LabelPlacement.overlapArea(LayoutRect(0, 0, 10, 10), LayoutRect(5, 5, 10, 10)), 25
        )
    }

    func testOverlapAreaOfAContainedRectangle() {
        XCTAssertEqual(
            LabelPlacement.overlapArea(LayoutRect(0, 0, 20, 20), LayoutRect(5, 5, 5, 5)), 25
        )
    }

    func testOutsideAreaInsideThePicture() {
        XCTAssertEqual(LabelPlacement.outsideArea(LayoutRect(10, 10, 20, 20), picture), 0)
    }

    func testOutsideAreaAcrossTheEdgeOfThePicture() {
        // 10 of the 20 units of width stick out, over a height of 10.
        XCTAssertEqual(LabelPlacement.outsideArea(LayoutRect(90, 0, 20, 10), picture), 100)
    }

    func testOutsideAreaOutsideThePicture() {
        XCTAssertEqual(LabelPlacement.outsideArea(LayoutRect(200, 200, 10, 10), picture), 100)
    }

    func testDistanceIsZeroWhenThePathCrossesTheRectangle() {
        let distance = LabelPlacement.polylineRectDistance(
            [LayoutPoint(0, 20), LayoutPoint(40, 20)], LayoutRect(10, 10, 20, 20)
        )
        XCTAssertEqual(distance, 0)
    }

    func testDistanceOfAPathBesideTheRectangle() {
        let distance = LabelPlacement.polylineRectDistance(
            [LayoutPoint(0, 40), LayoutPoint(40, 40)], LayoutRect(10, 10, 20, 20)
        )
        XCTAssertEqual(distance, 10, accuracy: 1e-3)
    }

    func testDistancesOfAPathWithoutSegments() {
        let path = [LayoutPoint(3, 4)]
        XCTAssertEqual(LabelPlacement.polylineRectDistance(path, LayoutRect(0, 0, 1, 1)), .infinity)
        XCTAssertEqual(LabelPlacement.pointPolylineDistance(LayoutPoint(0, 0), path), 0)
        XCTAssertNil(LabelPlacement.edgeRelativePose(path, LayoutPoint(0, 0)))
        XCTAssertNil(LabelPlacement.edgeNearestSegmentTangent(path, LayoutPoint(0, 0)))
    }

    func testClampedCenterStaysInside() {
        let box = LabelPlacement.LabelBox(
            width: 20, height: 10, padding: EdgeLabelPadding(x: 2, y: 2)
        )
        XCTAssertEqual(box.clamped(LayoutPoint(5, 5), to: picture), LayoutPoint(12, 7))
        XCTAssertEqual(box.clamped(LayoutPoint(50, 50), to: picture), LayoutPoint(50, 50))
        XCTAssertEqual(box.clamped(LayoutPoint(-5, -5), to: nil), LayoutPoint(-5, -5))
    }

    func testGridFindsNearbyRectangle() {
        let grid = LabelPlacement.ObstacleGrid(cellSize: 20, [LayoutRect(10, 10, 30, 30)])
        XCTAssertEqual(indices(in: grid, near: LayoutRect(15, 15, 5, 5)), [0])
    }

    func testGridMissesDistantRectangle() {
        let grid = LabelPlacement.ObstacleGrid(cellSize: 20, [LayoutRect(10, 10, 30, 30)])
        XCTAssertEqual(indices(in: grid, near: LayoutRect(200, 200, 5, 5)), [])
    }

    func testGridFindsAppendedRectangle() {
        var grid = LabelPlacement.ObstacleGrid(cellSize: 20)
        grid.append(LayoutRect(50, 50, 10, 10))
        XCTAssertEqual(indices(in: grid, near: LayoutRect(55, 55, 1, 1)), [0])
    }

    /// Rectangles in several cells are reported once, in the order of the cells: down
    /// the first column of cells, then down the next.
    func testGridReportsEachRectangleOnceInCellOrder() {
        let grid = LabelPlacement.ObstacleGrid(
            cellSize: 20,
            [LayoutRect(45, 5, 10, 10), LayoutRect(5, 25, 50, 10), LayoutRect(5, 5, 50, 50)]
        )
        XCTAssertEqual(indices(in: grid, near: LayoutRect(1, 1, 55, 55)), [2, 1, 0])
    }

    func testGridAcceptsExtremeRectangles() {
        let grid = LabelPlacement.ObstacleGrid(
            [LayoutRect(.nan, .nan, 1, 1), LayoutRect(10, 10, -200, 5), LayoutRect(1e30, 0, 1, 1)]
        )
        XCTAssertEqual(indices(in: grid, near: LayoutRect(1, 1, 1, 1)), [0])
    }

    private func indices(
        in grid: LabelPlacement.ObstacleGrid, near rect: LayoutRect
    ) -> [Int] {
        var indices: [Int] = []
        grid.forEachIndex(near: rect) { indices.append($0) }
        return indices
    }
}
