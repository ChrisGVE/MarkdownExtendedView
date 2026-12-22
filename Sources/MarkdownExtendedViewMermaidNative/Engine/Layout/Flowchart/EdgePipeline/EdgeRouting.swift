// EdgeRouting.swift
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

/// Routes the edges of a diagram one after the other.
///
/// The parts that the routed edges leave behind are changed in place: a copy of them
/// for each edge would make the work grow with the square of the number of edges.
struct EdgeRouting {
    let input: EdgePipeline.Input
    let ends: [EdgeEnds?]
    let ports: [EdgePortInfo]
    let laneOffsets: [Float]
    let obstacles: [Obstacle]
    let grid: RoutingGrid?
    private(set) var labels: RouteLabels
    /// The path of each edge, by index into `Graph.edges`; empty until it is routed.
    private(set) var paths: [[LayoutPoint]]
    /// The cells used by the edges routed so far, unless there are only a few edges.
    private var occupancy: EdgeOccupancy?
    /// The segments of the edges routed so far.
    private var existingSegments: [Routing.Segment] = []

    init(
        _ input: EdgePipeline.Input, ends: [EdgeEnds?], ports: [EdgePortInfo], lanes: EdgeLaneAssignments
    ) throws {
        let config = input.config
        self.input = input
        self.ends = ends
        self.ports = ports
        laneOffsets = lanes.effectiveOffsets(ports: ports, kind: input.graph.kind, config: config)
        obstacles = Routing.buildObstacles(nodes: input.nodes, subgraphs: input.subgraphs, config: config)
        grid = config.flowchart.routing.enableGridRouter && !input.isTinyGraph
            ? Routing.buildRoutingGrid(obstacles: obstacles, config: config)
            : nil
        labels = try RouteLabels(
            input, ends: ends, ports: ports, pairIndex: lanes.pairIndex, laneOffsets: laneOffsets,
            obstacles: Routing.buildLabelObstacles(nodes: input.nodes, subgraphs: input.subgraphs)
        )
        paths = Array(repeating: [], count: input.graph.edges.count)
        if !input.isTinyGraph && input.graph.edges.count > 2 {
            occupancy = EdgeOccupancy(
                cell: Float.maximum(config.nodeSpacing, LayoutConstants.minNodeSpacingFloor)
                    * LayoutConstants.edgeOccupancyCellRatio
            )
        }
    }

    // MARK: Routing

    /// Route the edges at the given indexes, in this order.
    mutating func routeEdges(in order: [Int]) throws {
        for index in order {
            try Task.checkCancellation()
            guard let ends = ends[index] else { continue }
            var points = try findPath(index, ends: ends)
            labels.sync(index, points: &points, updatesObstacle: true)
            try occupancy?.addPath(points)
            existingSegments.append(contentsOf: Routing.PathSegments(points))
            paths[index] = points
        }
    }

    private func findPath(_ index: Int, ends: EdgeEnds) throws -> [LayoutPoint] {
        let context = routeContext(index, ends: ends)
        let isClassOrER = input.graph.kind == .class || input.graph.kind == .er
        // Dotted links of these diagrams may cross the others.
        let ignoresExisting = isClassOrER && input.graph.edges[index].style == .dotted
        let existing = ignoresExisting ? [] : existingSegments
        let points = try Routing.routeEdgeWithAvoidance(
            context: context, occupancy: occupancy, grid: grid, existing: existing
        )
        return isClassOrER ? try directPath(context, existing: existing, insteadOf: points) ?? points : points
    }

    /// The direct path of an edge if it touches no obstacle and no label, and has fewer
    /// crossings, or as many with less overlap, than `points`.
    private func directPath(
        _ context: RouteContext, existing: [Routing.Segment], insteadOf points: [LayoutPoint]
    ) throws -> [LayoutPoint]? {
        var context = context
        context.fastRoute = true
        let direct = try Routing.routeEdgeWithAvoidance(
            context: context, occupancy: nil, grid: nil, existing: existing
        )
        let obstacleHits = Routing.pathObstacleIntersections(
            of: direct, obstacles: obstacles, fromId: context.fromId, toId: context.toId
        )
        let labelHits = Routing.pathLabelIntersections(
            of: direct, labelObstacles: labels.obstacles, ignoring: context.preferredLabelId
        )
        guard obstacleHits == 0 && labelHits == 0 else { return nil }
        let new = Routing.edgeCrossings(of: direct, withExisting: existingSegments)
        let current = Routing.edgeCrossings(of: points, withExisting: existingSegments)
        let isBetter = new.crossings < current.crossings
            || (new.crossings == current.crossings && new.overlap + 0.25 < current.overlap)
        return isBetter ? direct : nil
    }

    /// Everything the router needs to know about the edge at `index`.
    private func routeContext(_ index: Int, ends: EdgeEnds) -> RouteContext {
        let graph = input.graph
        let config = input.config
        let edge = graph.edges[index]
        let port = ports[index]
        let isFlowchart = graph.kind == .flowchart
        let startsAtOutline = graph.kind == .class || graph.kind == .er
        var context = RouteContext(
            fromId: edge.from, toId: edge.to, from: ends.from, to: ends.to,
            direction: graph.direction, config: config,
            obstacles: obstacles, labelObstacles: labels.obstacles,
            startSide: port.startSide, endSide: port.endSide,
            stubLength: startsAtOutline
                ? 0 : Routing.portStubLength(config: config, from: ends.from, to: ends.to)
        )
        context.fastRoute = input.isTinyGraph
        context.baseOffset = laneOffsets[index]
        context.startOffset = port.startOffset
        context.endOffset = port.endOffset
        if edge.arrowStart {
            context.startInset = EdgeGeometry.arrowheadInset(kind: graph.kind, arrowhead: edge.arrowStartKind)
        }
        if edge.arrowEnd {
            context.endInset = EdgeGeometry.arrowheadInset(kind: graph.kind, arrowhead: edge.arrowEndKind)
        }
        context.preferShorterTies = !(isFlowchart && Self.hasProminentLabel(edge))
        if let plan = labels.plans[index] {
            context.preferredLabelId = plan.obstacleId
            context.preferredLabelObstacle = labels.obstacles[plan.obstacleIndex]
            if graph.kind == .class { context.preferredLabelCenter = plan.center }
        }
        if isFlowchart {
            context.preferredLabelClearance = Float.maximum(
                Float.maximum(labels.padding.x, labels.padding.y) + config.nodeSpacing * 0.25, 8
            )
        }
        context.forcePreferredLabelVia = !isFlowchart
        context.coarseGridRetry = isFlowchart
        return context
    }

    /// Whether an edge has a label at one of its ends, or a long one.
    private static func hasProminentLabel(_ edge: Edge) -> Bool {
        if edge.startLabel != nil || edge.endLabel != nil { return true }
        return edge.label.map {
            $0.unicodeScalars.count >= LayoutConstants.flowchartEdgeLabelWrapTriggerChars
        } ?? false
    }

    // MARK: Tidying

    /// Remove needless crossings, overlaps and turns, then bring the labels in line with
    /// the changed paths.
    mutating func tidyPaths() throws {
        try cleanUpPaths()
        try syncLabels()
    }

    mutating func cleanUpPaths() throws {
        try PostRoute.applyEdgePathCleanup(
            graph: input.graph, nodes: input.nodes, routedPoints: &paths, config: input.config
        )
    }

    /// Bring labels and paths together again. In a flowchart, this can lead a path into
    /// a node, so paths are then led around the nodes once more.
    mutating func syncLabels() throws {
        for index in paths.indices {
            try Task.checkCancellation()
            labels.sync(index, points: &paths[index], updatesObstacle: false)
        }
        guard input.graph.kind == .flowchart else { return }
        try PathCleanup.detourFlowchartPathsAroundNonEndpointNodes(
            graph: input.graph, nodes: input.nodes, routedPoints: &paths, config: input.config
        )
        PathCleanup.simplifyFlowchartAxisOscillations(&paths)
        try PathCleanup.detourFlowchartPathsAroundNonEndpointNodes(
            graph: input.graph, nodes: input.nodes, routedPoints: &paths, config: input.config
        )
    }
}
