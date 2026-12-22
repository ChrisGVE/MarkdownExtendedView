// LabelPenaltyTests.swift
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

/// The tests of the Rust module `label_placement` for anchors and penalties.
final class LabelPenaltyTests: XCTestCase {
    private let horizontal = [LayoutPoint(0, 15), LayoutPoint(40, 15)]
    private let box = LabelPlacement.LabelBox(
        width: 20, height: 10, padding: EdgeLabelPadding(x: 0, y: 0)
    )

    private func context(
        kind: DiagramKind = .flowchart, path: [LayoutPoint],
        edges: LabelPlacement.EdgeObstacles? = nil
    ) -> LabelPlacement.LabelPenaltyContext {
        LabelPlacement.LabelPenaltyContext(
            kind: kind, occupied: LabelPlacement.ObstacleGrid(), nodeObstacleCount: 0,
            edgeObstacles: edges ?? LabelPlacement.EdgeObstacles(paths: [], pad: 0),
            edgeIndex: 0, ownPath: path, bounds: nil
        )
    }

    func testTouchingTheOwnEdgeCostsMoreThanAClearPlace() {
        let context = context(path: horizontal)
        let touching = LabelPlacement.labelPenalties(
            LayoutRect(10, 10, 20, 10), anchorX: 20, anchorY: 15, box: box, in: context
        )
        let clear = LabelPlacement.labelPenalties(
            LayoutRect(10, 16, 20, 10), anchorX: 20, anchorY: 15, box: box, in: context
        )
        XCTAssertGreaterThan(touching.primary, clear.primary)
    }

    func testAPlaceFarFromTheOwnEdgeCostsMore() {
        let context = context(path: horizontal)
        let near = LabelPlacement.labelPenalties(
            LayoutRect(10, 14, 20, 10), anchorX: 20, anchorY: 15, box: box, in: context
        )
        let far = LabelPlacement.labelPenalties(
            LayoutRect(10, 44, 20, 10), anchorX: 20, anchorY: 15, box: box, in: context
        )
        XCTAssertGreaterThan(far.primary, near.primary)
    }

    func testTouchingAnotherEdgeCostsMoreThanAClearPlace() {
        let obstacles = LabelPlacement.EdgeObstacles(
            owners: [1],
            grid: LabelPlacement.ObstacleGrid(cellSize: 20, [LayoutRect(29.5, 0, 1, 50)])
        )
        let context = context(
            path: [LayoutPoint(0, 15), LayoutPoint(100, 15)], edges: obstacles
        )
        let touching = LabelPlacement.labelPenalties(
            LayoutRect(24, 10, 20, 10), anchorX: 34, anchorY: 15, box: box, in: context
        )
        let clear = LabelPlacement.labelPenalties(
            LayoutRect(60, 10, 20, 10), anchorX: 70, anchorY: 15, box: box, in: context
        )
        XCTAssertGreaterThan(touching.primary, clear.primary)
    }

    func testAnchorIsTheMiddleOfTheEdge() {
        let anchor = LabelPlacement.edgeLabelAnchor(on: [LayoutPoint(0, 0), LayoutPoint(100, 0)])
        XCTAssertEqual(
            anchor, LabelPlacement.PathAnchor(x: 50, y: 0, directionX: 1, directionY: 0)
        )
    }

    func testAnchorNearAPointLiesOnTheNearestSegment() throws {
        let path = [LayoutPoint(0, 0), LayoutPoint(100, 0), LayoutPoint(100, 100)]
        let anchor = try XCTUnwrap(
            LabelPlacement.edgeLabelAnchor(on: path, nearestTo: LayoutPoint(100, 60))
        )
        XCTAssertEqual(anchor.directionX, 0, accuracy: 0.1)
        XCTAssertGreaterThan(anchor.directionY, 0.9)
    }

    func testAnchorsOfPathsWithoutSegments() {
        let point = [LayoutPoint(5, 5)]
        XCTAssertNil(LabelPlacement.edgeLabelAnchor(on: point, nearestTo: LayoutPoint(0, 0)))
        XCTAssertNil(LabelPlacement.edgeLabelAnchor(on: point, atFraction: 0.5))
        XCTAssertEqual(
            LabelPlacement.searchAnchors(on: point, near: nil, terminalSegments: true),
            [LabelPlacement.PathAnchor(x: 0, y: 0, directionX: 1, directionY: 0)]
        )
    }

    func testLabelsOfParallelEdgesAreSpreadAlongThem() throws {
        let path = [LayoutPoint(0, 0), LayoutPoint(100, 0)]
        var edges = (0..<3).map { _ in
            EdgeLayout.plain(from: "S", to: "G", points: path, label: .sized(8, 8))
        }
        edges.append(.plain(from: "S", to: "X", points: path))
        let fractions = LabelPlacement.edgeLabelBundleFractions(edges)
        let first = try XCTUnwrap(fractions[0])
        let second = try XCTUnwrap(fractions[1])
        let third = try XCTUnwrap(fractions[2])
        XCTAssertLessThan(first, second)
        XCTAssertLessThan(second, third)
        XCTAssertNil(fractions[3])
    }
}
