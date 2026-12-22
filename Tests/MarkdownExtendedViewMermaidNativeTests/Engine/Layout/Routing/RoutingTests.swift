// RoutingTests.swift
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

/// The unit tests that the Rust renderer has for its edge router, and tests of
/// input that a careless or hostile diagram can produce.
final class RoutingTests: XCTestCase {
    private func point(_ x: Float, _ y: Float) -> LayoutPoint { LayoutPoint(x: x, y: y) }

    private func node(_ id: String, x: Float, size: Float = 40) -> NodeLayout {
        RoutingRecordings.node(id, LayoutRect(x: x, y: 0, width: size, height: size))
    }

    /// An edge from left to right between two nodes in one row.
    private func context(
        from: NodeLayout, to: NodeLayout, config: LayoutConfig = LayoutConfig(), obstacles: [Obstacle] = []
    ) -> RouteContext {
        RouteContext(
            fromId: from.id, toId: to.id, from: from, to: to, direction: .leftRight, config: config,
            obstacles: obstacles, labelObstacles: [], startSide: .right, endSide: .left,
            stubLength: Routing.portStubLength(config: config, from: from, to: to)
        )
    }

    // MARK: Tests of the Rust renderer

    func testBendCountTracksTurns() {
        XCTAssertEqual(Routing.pathBendCount([point(0, 0), point(10, 0), point(20, 0)]), 0)
        XCTAssertEqual(Routing.pathBendCount([point(0, 0), point(10, 0), point(10, 10), point(20, 10)]), 2)
    }

    func testLabelAnchorIsHalfWayAlongThePath() throws {
        let anchor = try XCTUnwrap(Routing.edgeLabelAnchor(of: [point(0, 0), point(20, 0), point(20, 100)]))
        XCTAssertEqual(anchor.x, 20, accuracy: 1e-3)
        XCTAssertEqual(anchor.y, 40, accuracy: 1e-3)
    }

    func testRouteAvoidsOccupiedLane() throws {
        let from = node("A", x: 0)
        let to = node("B", x: 200)
        var occupancy = EdgeOccupancy(cell: LayoutConfig().nodeSpacing * LayoutConstants.edgeOccupancyCellRatio)
        try occupancy.addPath([
            Routing.anchorPoint(node: from, side: .right, offset: 0),
            Routing.anchorPoint(node: to, side: .left, offset: 0),
        ])
        let path = try Routing.routeEdgeWithAvoidance(
            context: context(from: from, to: to), occupancy: occupancy, grid: nil, existing: []
        )
        XCTAssertGreaterThan(path.count, 2)
    }

    func testTinyNodes() throws {
        let path = try Routing.routeEdgeWithAvoidance(
            context: context(from: node("A", x: 0, size: 1), to: node("B", x: 50, size: 1)),
            occupancy: nil, grid: nil, existing: []
        )
        XCTAssertFalse(path.isEmpty)
    }

    func testGridRouterAvoidsBlockingObstacle() throws {
        var config = LayoutConfig()
        config.flowchart.routing.gridCell = 10
        let from = node("A", x: 0)
        let to = node("B", x: 220)
        let blocker = Obstacle(id: "blocker", rect: LayoutRect(x: 90, y: -10, width: 80, height: 60))
        let grid = try XCTUnwrap(Routing.buildRoutingGrid(obstacles: [blocker], config: config))
        let context = context(from: from, to: to, config: config, obstacles: [blocker])
        let start = Routing.anchorPoint(node: from, side: .right, offset: 0)
        let end = Routing.anchorPoint(node: to, side: .left, offset: 0)
        let path = try XCTUnwrap(Routing.routeEdgeWithGrid(
            context: context, grid: grid, occupancy: nil,
            from: Routing.portStubPoint(from: start, side: .right, length: context.stubLength),
            to: Routing.portStubPoint(from: end, side: .left, length: context.stubLength)
        ))
        XCTAssertEqual(
            Routing.pathObstacleIntersections(of: path, obstacles: [blocker], fromId: "A", toId: "B"), 0
        )
    }

    func testLabelIntersectionsCanIgnoreTheOwnLabel() {
        let path = [point(0, 0), point(100, 0)]
        let labels = [
            Obstacle(id: "label:0", rect: LayoutRect(x: 40, y: -5, width: 20, height: 10)),
            Obstacle(id: "label:1", rect: LayoutRect(x: 70, y: -5, width: 20, height: 10)),
        ]
        XCTAssertEqual(Routing.pathLabelIntersections(of: path, labelObstacles: labels, ignoring: nil), 2)
        XCTAssertEqual(Routing.pathLabelIntersections(of: path, labelObstacles: labels, ignoring: "label:0"), 1)
    }

    func testRoutePassesThroughPreferredLabelCenter() throws {
        var context = context(from: node("A", x: 0), to: node("B", x: 220))
        context.preferredLabelId = "label:0"
        context.preferredLabelCenter = point(120, 84)
        let path = try Routing.routeEdgeWithAvoidance(
            context: context, occupancy: nil, grid: nil, existing: []
        )
        XCTAssertLessThanOrEqual(Routing.polylineDistance(points: path, to: point(120, 84)), 0.51)
    }

    func testRouteAvoidsThePlaceReservedForItsLabel() throws {
        let label = Obstacle(id: "label:0", rect: LayoutRect(x: 95, y: -12, width: 70, height: 24))
        var context = context(from: node("A", x: 0), to: node("B", x: 220))
        context.labelObstacles = [label]
        context.preferShorterTies = false
        context.preferredLabelId = label.id
        context.preferredLabelObstacle = label
        context.preferredLabelClearance = 10
        context.forcePreferredLabelVia = false
        let path = try Routing.routeEdgeWithAvoidance(
            context: context, occupancy: nil, grid: nil, existing: []
        )
        let zone = Routing.expanded(label.rect, by: 10)
        XCTAssertEqual(Routing.intersections(of: path, with: [zone]), 0, "\(path)")
    }

    // MARK: Bounds

    /// Spacing settings have no upper limit, so sizes can reach infinity.
    func testHugeAndMissingNumbersDoNotTrap() throws {
        for size in [Float.greatestFiniteMagnitude, .infinity, .nan] {
            var config = LayoutConfig()
            config.nodeSpacing = size
            let from = node("A", x: 0, size: size)
            let to = node("B", x: size)
            let nodes = [from, to]
            let obstacles = nodes.map { Obstacle(id: $0.id + "'", rect: Routing.box(of: $0)) }
            let grid = Routing.buildRoutingGrid(obstacles: obstacles, config: config)
            let path = try Routing.routeEdgeWithAvoidance(
                context: context(from: from, to: to, config: config, obstacles: obstacles),
                occupancy: EdgeOccupancy(cell: size), grid: grid, existing: []
            )
            XCTAssertFalse(path.isEmpty)
            XCTAssertEqual(EdgeOccupancy(cell: 8).weight(at: point(size, -size)), 0)
        }
    }

    func testSelfLoopOfANodeFarOutside() throws {
        let node = RoutingRecordings.node("A", LayoutRect(x: 200_000, y: 0, width: 40, height: 40))
        XCTAssertEqual(
            try Routing.routeEdgeWithAvoidance(
                context: context(from: node, to: node), occupancy: nil, grid: nil, existing: []
            ),
            Routing.selfLoop(node: node, direction: .leftRight, config: LayoutConfig())
        )
    }

    func testRayFromOutsideMeetsTheNearSideOfAnEllipse() {
        XCTAssertEqual(
            Routing.rayEllipseIntersection(
                origin: point(-8, 0), direction: point(1, 0), center: point(0, 0), radiusX: 4, radiusY: 3
            ),
            point(-4, 0)
        )
        XCTAssertNil(Routing.rayEllipseIntersection(
            origin: point(-10, 0), direction: point(-1, 0), center: point(0, 0), radiusX: 5, radiusY: 3
        ))
    }

    func testGridHasALimitedNumberOfCells() {
        let far = [Float(0), 1_000_000].map {
            Obstacle(id: "\($0)", rect: LayoutRect(x: $0, y: $0, width: 10, height: 10))
        }
        XCTAssertNil(Routing.buildRoutingGrid(obstacles: far, config: LayoutConfig()))
        XCTAssertNil(Routing.buildRoutingGrid(obstacles: [], config: LayoutConfig()))
    }

    func testOccupancyOfAnEndlessPathCanBeCancelled() async {
        let task = Task {
            var occupancy = EdgeOccupancy(cell: 8)
            try occupancy.addPath([LayoutPoint(x: 0, y: 0), LayoutPoint(x: 1e30, y: 0)])
        }
        task.cancel()
        let result = await task.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError) }
    }

    func testRoutingStopsWhenCancelled() async {
        let context = context(from: node("A", x: 0), to: node("B", x: 220))
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try Routing.routeEdgeWithAvoidance(context: context, occupancy: nil, grid: nil, existing: [])
        }
        let result = await task.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError) }
    }

    // MARK: Pairs of nodes

    func testEdgePairCountsIgnoreTheDirection() {
        let edges = [("b", "a"), ("a", "b"), ("a", "c")].map { RoutingRecordings.edge(from: $0.0, to: $0.1) }
        let counts = Routing.buildEdgePairCounts(edges)
        XCTAssertEqual(counts.count, 2)
        XCTAssertEqual(counts[EdgePairKey(edges[0])], 2)
        XCTAssertEqual(EdgePairKey(edges[0]).first, "a")
    }

    func testPortAxisFollowsTheSide() {
        XCTAssertEqual(EdgeSide.left.portAxis, .y)
        XCTAssertEqual(EdgeSide.bottom.portAxis, .x)
    }
}
