// EdgePipelineRecordingTests.swift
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

/// Compares every step of the edge pipeline with the recorded steps of the Rust
/// renderer. All comparisons are exact.
final class EdgePipelineRecordingTests: XCTestCase {
    func testDiagrams() throws {
        try assertPipeline("diagrams")
    }

    func testMoreSources() throws {
        try assertPipeline("sources")
    }

    /// The steps joined together, as the layout calls them.
    func testWholePipeline() throws {
        for scene in try EdgePipelineRecordings.scenes("sources") {
            let edges = try EdgePipeline.buildRoutedEdges(try scene.input())
            try PipelineComparison(scene).compareEdges(edges)
        }
    }

    func testScenes() throws {
        try assertPipeline("scenes")
    }

    private func assertPipeline(_ name: String) throws {
        for scene in try EdgePipelineRecordings.scenes(name) {
            try PipelineComparison(scene).run()
        }
    }
}

/// Runs the steps for one diagram and compares each result.
private struct PipelineComparison {
    let scene: RecordedPipeline
    let input: EdgePipeline.Input

    init(_ scene: RecordedPipeline) throws {
        self.scene = scene
        input = try scene.input()
    }

    func run() throws {
        let ends = try EdgeEnds.resolve(input)
        let ports = try PortAssignment.assignPorts(input, ends: ends)
        try comparePorts(ports)
        let lanes = try EdgeLaneAssignments.planEdgeLanes(graph: input.graph, ends: ends, config: input.config)
        compareLanes(lanes, ports: ports)
        let order = RouteOrder.routeOrder(
            graph: input.graph, ends: ends, layoutNodeCount: input.layoutNodeCount
        )
        XCTAssertEqual(order, scene.order, scene.name)

        var routing = try EdgeRouting(input, ends: ends, ports: ports, lanes: lanes)
        XCTAssertEqual(reserved(routing.labels), scene.reserved, scene.name)
        try routing.routeEdges(in: order)
        XCTAssertEqual(reserved(routing.labels), scene.reservedRouted, scene.name)
        var expected = [[LayoutPoint]](repeating: [], count: scene.edges.count)
        apply(scene.routed, to: &expected)
        XCTAssertEqual(routing.paths, expected, "\(scene.name), routed")
        XCTAssertEqual(routing.labels.anchors, anchors(scene.routed), "\(scene.name), routed")

        try routing.cleanUpPaths()
        apply(scene.cleaned, to: &expected)
        XCTAssertEqual(routing.paths, expected, "\(scene.name), cleaned")

        try routing.syncLabels()
        apply(scene.final, to: &expected)
        XCTAssertEqual(routing.paths, expected, "\(scene.name), final")
        XCTAssertEqual(routing.labels.anchors, anchors(scene.final), "\(scene.name), final")
        comparePlan(FlowchartLayoutPlan.fromCurrentPipeline(routing, lanes: lanes), ports: ports)
        try compareEdges(PostRoute.buildEdgeLayouts(
            input, routedPoints: routing.paths, labelAnchors: routing.labels.anchors
        ))
    }

    private func apply(_ step: RecordedPipeline.Paths, to paths: inout [[LayoutPoint]]) {
        for change in step.paths { paths[change.edge] = RoutingRecordings.points(change.path) }
    }

    private func anchors(_ step: RecordedPipeline.Paths) -> [LayoutPoint?] {
        (step.anchors ?? []).map { $0.map(EdgePipelineRecordings.point) }
    }

    private func comparePorts(_ ports: [EdgePortInfo]) throws {
        let expected = try scene.ports.map { port in
            EdgePortInfo(
                startSide: try RoutingRecordings.side(named: port.sides[0]),
                endSide: try RoutingRecordings.side(named: port.sides[1]),
                startOffset: port.offsets[0], endOffset: port.offsets[1]
            )
        }
        XCTAssertEqual(ports, expected, scene.name)
    }

    private func compareLanes(_ lanes: EdgeLaneAssignments, ports: [EdgePortInfo]) {
        XCTAssertEqual(lanes.pairIndex, scene.lanes.index, scene.name)
        XCTAssertEqual(lanes.pairTotal, scene.lanes.total, scene.name)
        XCTAssertEqual(lanes.crossEdgeOffsets, scene.lanes.cross, scene.name)
        XCTAssertEqual(
            lanes.effectiveOffsets(ports: ports, kind: input.graph.kind, config: input.config),
            scene.lanes.offsets, scene.name
        )
    }

    private func reserved(_ labels: RouteLabels) -> [RecordedPipeline.Reserved] {
        labels.plans.enumerated().compactMap { edge, plan in
            plan.map { plan in
                let box = labels.obstacles[plan.obstacleIndex].rect
                return RecordedPipeline.Reserved(
                    edge: edge, index: plan.obstacleIndex, id: plan.obstacleId,
                    center: [plan.center.x, plan.center.y], box: [box.x, box.y, box.width, box.height]
                )
            }
        }
    }

    private func comparePlan(_ plan: FlowchartLayoutPlan, ports: [EdgePortInfo]) {
        guard let expected = scene.plan else { return }
        XCTAssertEqual(plan.isConsistent, expected.isConsistent, scene.name)
        XCTAssertEqual(plan.ports, expected.ports.map { port in
            FlowchartLayoutPlan.Port(
                edgeIndex: port.edge, from: port.from, to: port.to, info: ports[port.edge],
                startPoint: EdgePipelineRecordings.point(port.start),
                endPoint: EdgePipelineRecordings.point(port.end), stubLength: port.stub
            )
        }, scene.name)
        XCTAssertEqual(plan.bundles.map { [$0.key.first, $0.key.second] }, expected.bundles.map(\.key), scene.name)
        XCTAssertEqual(plan.bundles.map { bundle in
            bundle.lanes.map { lane in
                [Float(lane.edgeIndex), Float(lane.laneIndex), Float(lane.laneCount), lane.baseOffset,
                 lane.crossEdgeOffset, lane.effectiveOffset]
            }
        }, expected.bundles.map(\.lanes), scene.name)
        XCTAssertEqual(
            plan.routes.map { ["\($0.approachStart)", "\($0.approachEnd)"] }, expected.approaches, scene.name
        )
    }

    /// Compare the edges of the finished layout.
    func compareEdges(_ edges: [EdgeLayout]) throws {
        var paths = [[LayoutPoint]](repeating: [], count: scene.edges.count)
        for step in [scene.routed, scene.cleaned, scene.final] { apply(step, to: &paths) }
        let anchors = anchors(scene.final)
        let expected = input.graph.edges.enumerated().map { index, edge in
            EdgeLayout(
                from: edge.from, to: edge.to, label: input.labels[index], startLabel: input.startLabels[index],
                endLabel: input.endLabels[index], labelAnchor: anchors[index], startLabelAnchor: nil,
                endLabelAnchor: nil, points: paths[index], directed: edge.directed,
                arrowStart: edge.arrowStart, arrowEnd: edge.arrowEnd, arrowStartKind: edge.arrowStartKind,
                arrowEndKind: edge.arrowEndKind, startDecoration: edge.startDecoration,
                endDecoration: edge.endDecoration, style: edge.style,
                overrideStyle: scene.edgeStylesResolved[index].value
            )
        }
        XCTAssertEqual(edges, expected, scene.name)
    }
}
