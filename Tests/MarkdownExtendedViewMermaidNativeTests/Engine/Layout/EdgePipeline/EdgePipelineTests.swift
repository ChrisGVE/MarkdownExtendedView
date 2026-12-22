// EdgePipelineTests.swift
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

/// The unit tests of the Rust renderer for these steps, and cases without a recording.
final class EdgePipelineTests: XCTestCase {
    private func node(
        _ id: String, x: Float = 0, y: Float = 0, width: Float = 80, height: Float = 40,
        shape: NodeShape = .rectangle
    ) -> NodeLayout {
        RoutingRecordings.node(id, LayoutRect(x: x, y: y, width: width, height: height), shape: shape)
    }

    private func edge(_ from: String, _ to: String, label: String? = "label") -> Edge {
        var edge = RoutingRecordings.edge(from: from, to: to)
        edge.label = label
        return edge
    }

    private func input(
        _ edges: [Edge], nodes: [NodeLayout], kind: DiagramKind = .flowchart
    ) -> EdgePipeline.Input {
        var graph = Graph()
        graph.kind = kind
        graph.direction = .leftRight
        graph.edges = edges
        var layouts = SortedMap<String, NodeLayout>()
        for node in nodes {
            graph.ensureNode(node.id)
            layouts[node.id] = node
        }
        let labels = [TextBlock?](repeating: nil, count: edges.count)
        return EdgePipeline.Input(
            graph: graph, nodes: layouts, subgraphs: [], config: LayoutConfig(),
            layoutNodeCount: nodes.count, labels: labels, startLabels: labels, endLabels: labels,
            isTinyGraph: false
        )
    }

    // MARK: Ports

    func testAxisWideTrackSkipsSimplePassThroughAxis() {
        let track = PortTrack.portTrack(
            node: node("n", width: 120, height: 80, shape: .diamond), side: .top, degree: 3,
            sideCount: 1, oppositeCount: 1
        )
        XCTAssertEqual(track, .side(.top))
    }

    func testAxisWideTrackEngagesForRealSameAxisContention() {
        let track = PortTrack.portTrack(
            node: node("n", width: 120, height: 80, shape: .diamond), side: .top, degree: 3,
            sideCount: 2, oppositeCount: 1
        )
        XCTAssertEqual(track, .axis(.x))
    }

    func testBackEdgeWithoutVisibleNodesKeepsItsSides() {
        let fallback = EdgeSideChoice(start: .bottom, end: .bottom, isBackward: true)
        let ends = EdgeEnds(from: node("a"), to: node("b", x: 200))
        XCTAssertEqual(
            PortAssignment.chooseOuterBackEdgeSides(
                ends, direction: .leftRight, bounds: nil, fallback: fallback
            ),
            fallback
        )
    }

    // MARK: Lanes

    func testLanePlannerAssignsStablePairIndices() throws {
        let input = input(
            [edge("A", "B"), edge("B", "A"), edge("A", "C")],
            nodes: [node("A"), node("B", x: 160), node("C", x: 320)]
        )
        let lanes = try EdgeLaneAssignments.planEdgeLanes(
            graph: input.graph, ends: try EdgeEnds.resolve(input), config: input.config
        )
        XCTAssertEqual(lanes.pairCounts[EdgePairKey(edge("A", "B"))], 2)
        XCTAssertEqual(lanes.pairCounts[EdgePairKey(edge("A", "C"))], 1)
        XCTAssertEqual(lanes.pairIndex, [0, 1, 0])
        XCTAssertEqual(lanes.crossEdgeOffsets, [0, 0, 0])
    }

    func testPlanGroupsParallelEdgesIntoBundleLanes() throws {
        let input = input([edge("A", "B"), edge("A", "B")], nodes: [node("A"), node("B", x: 160)])
        let ends = try EdgeEnds.resolve(input)
        let lanes = try EdgeLaneAssignments.planEdgeLanes(graph: input.graph, ends: ends, config: input.config)
        let ports = [-8, 8].map { (offset: Float) in
            EdgePortInfo(startSide: .right, endSide: .left, startOffset: offset, endOffset: offset)
        }
        let routing = try EdgeRouting(input, ends: ends, ports: ports, lanes: lanes)
        let plan = FlowchartLayoutPlan.fromCurrentPipeline(routing, lanes: lanes)

        XCTAssertTrue(plan.isConsistent)
        XCTAssertEqual(plan.bundles.count, 1)
        let bundle = try XCTUnwrap(plan.bundles.first)
        XCTAssertEqual(bundle.lanes.count, 2)
        XCTAssertLessThan(bundle.lanes[0].effectiveOffset, bundle.lanes[1].effectiveOffset)
    }

    // MARK: Labels

    private func routeLabels(
        kind: DiagramKind, labels: [TextBlock?], padding: EdgeLabelPadding, center: LayoutPoint
    ) -> RouteLabels {
        let id = "edge-label-reserved:0"
        return RouteLabels(
            kind: kind, labels: labels, padding: padding,
            obstacles: [Obstacle(id: id, rect: LayoutRect(x: 0, y: 0, width: 0, height: 0))],
            plans: [RouteLabelPlan(obstacleId: id, obstacleIndex: 0, progress: 0.5, center: center)],
            anchors: [nil]
        )
    }

    func testSyncPreservesReservedCenterForFlowcharts() {
        var points = [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 40, y: 0)]
        var labels = routeLabels(
            kind: .flowchart, labels: [TextBlock(lines: ["hello"], width: 20, height: 10)],
            padding: EdgeLabelPadding(x: 4, y: 2), center: LayoutPoint(x: 20, y: 6)
        )
        labels.sync(0, points: &points, updatesObstacle: true)

        let box = LayoutRect(x: 6, y: -1, width: 28, height: 14)
        XCTAssertEqual(labels.anchors, [LayoutPoint(x: 20, y: 6)])
        XCTAssertEqual(labels.obstacles.map(\.rect), [box])
        XCTAssertEqual(Routing.intersections(of: points, with: [box]), 0)
    }

    func testSyncTracksPathShiftForOtherDiagrams() {
        var points = [LayoutPoint(x: 0, y: 10), LayoutPoint(x: 40, y: 10)]
        var labels = routeLabels(
            kind: .class, labels: [], padding: EdgeLabelPadding(x: 0, y: 0), center: LayoutPoint(x: 20, y: 0)
        )
        labels.sync(0, points: &points, updatesObstacle: false)

        XCTAssertEqual(labels.anchors, [LayoutPoint(x: 20, y: 10)])
        XCTAssertLessThanOrEqual(
            Routing.polylineDistance(points: points, to: LayoutPoint(x: 20, y: 10)), 0.6
        )
    }

    func testNoPlaceIsReservedWhenANodeStandsForALabel() {
        func reserves(_ kind: DiagramKind, _ ids: String...) -> Bool {
            var nodes = SortedMap<String, NodeLayout>()
            for id in ids { nodes[id] = node(id) }
            return RouteLabels.shouldRouteLabelsVia(kind: kind, nodes: nodes)
        }
        XCTAssertTrue(reserves(.flowchart, "a", "__elabel_0"))
        XCTAssertFalse(reserves(.flowchart, "a", "__elabel_0__"))
        XCTAssertFalse(reserves(.er, "a"))
    }

    // MARK: Whole pipeline

    func testGraphWithoutEdges() throws {
        XCTAssertEqual(try EdgePipeline.buildRoutedEdges(input([], nodes: [node("a")])), [])
    }

    func testEdgeToMissingNodeHasNoPath() throws {
        let edges = try EdgePipeline.buildRoutedEdges(
            input([edge("a", "gone"), edge("a", "b")], nodes: [node("a"), node("b", x: 200)])
        )
        XCTAssertEqual(edges.map(\.points.isEmpty), [true, false])
    }

    func testShortLabelListsAreAccepted() throws {
        var input = input([edge("a", "b")], nodes: [node("a"), node("b", x: 200)])
        input.labels = []
        input.startLabels = []
        input.endLabels = []
        let edges = try EdgePipeline.buildRoutedEdges(input)
        XCTAssertEqual(edges.map(\.label), [nil])
    }

    func testCancelledTaskStopsThePipeline() async {
        let input = input([edge("a", "b")], nodes: [node("a"), node("b", x: 200)])
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            _ = try EdgePipeline.buildRoutedEdges(input)
        }
        do {
            try await task.value
            XCTFail("expected a CancellationError")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }
}
