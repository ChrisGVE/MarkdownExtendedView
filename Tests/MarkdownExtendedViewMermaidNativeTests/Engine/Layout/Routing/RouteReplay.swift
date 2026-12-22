// RouteReplay.swift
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

/// Repeats the recorded router calls of one diagram in their order.
///
/// The paths of earlier edges and the occupancy are built up here as they were in
/// the recorded run, so a deviation in one call shows in the later ones too.
struct RouteReplay {
    let scene: RecordedScene
    let graph: Graph
    let config: LayoutConfig
    let nodes: SortedMap<String, NodeLayout>
    let obstacles: [Obstacle]
    let grid: RoutingGrid?
    private var labelObstacles: [Obstacle]
    private var occupancy: EdgeOccupancy?
    private var existing: [Routing.Segment] = []

    init(_ scene: RecordedScene) throws {
        self.scene = scene
        graph = try scene.graph()
        config = scene.layoutConfig()
        nodes = try scene.nodeLayouts()
        obstacles = scene.obstacles.map(\.obstacle)
        labelObstacles = scene.labelObstacles.map(\.obstacle)
        grid = Routing.buildRoutingGrid(obstacles: obstacles, config: config)
        occupancy = scene.occupancyCell.map(EdgeOccupancy.init)
    }

    /// Repeat one call and return the path found.
    mutating func route(_ step: RecordedScene.Step) throws -> [LayoutPoint] {
        for change in step.labelChanges ?? [] {
            if change.index < labelObstacles.count {
                labelObstacles[change.index] = change.obstacle.obstacle
            } else {
                labelObstacles.append(change.obstacle.obstacle)
            }
        }
        let path = try Routing.routeEdgeWithAvoidance(
            context: try context(step),
            occupancy: step.occupancy ? occupancy : nil,
            grid: step.grid ? grid : nil,
            existing: step.existing ? existing : []
        )
        if let kept = step.kept.map(RoutingRecordings.points) {
            try occupancy?.addPath(kept)
            existing.append(contentsOf: Routing.PathSegments(kept))
        }
        return path
    }

    private func context(_ step: RecordedScene.Step) throws -> RouteContext {
        let ids = scene.edges[step.edge]
        func end(_ id: String, _ recorded: RecordedScene.End?) throws -> NodeLayout {
            guard let recorded else { return try XCTUnwrap(nodes[id]) }
            return RoutingRecordings.node(
                id, RoutingRecordings.rect(recorded.box), shape: try RoutingRecordings.shape(named: recorded.shape)
            )
        }
        var context = RouteContext(
            fromId: ids[0], toId: ids[1],
            from: try end(ids[0], step.from), to: try end(ids[1], step.to),
            direction: graph.direction, config: config,
            obstacles: obstacles, labelObstacles: labelObstacles,
            startSide: try RoutingRecordings.side(named: step.startSide),
            endSide: try RoutingRecordings.side(named: step.endSide),
            stubLength: step.stub
        )
        context.fastRoute = step.fast
        context.baseOffset = step.baseOffset
        context.startOffset = step.offsets[0]
        context.endOffset = step.offsets[1]
        context.startInset = step.insets[0]
        context.endInset = step.insets[1]
        context.preferShorterTies = step.shorterTies
        context.preferredLabelId = step.labelId
        context.preferredLabelCenter = step.labelCenter.map { RoutingRecordings.points($0)[0] }
        context.preferredLabelObstacle = step.labelIndex.map { labelObstacles[$0] }
        context.preferredLabelClearance = step.clearance
        context.forcePreferredLabelVia = step.forceVia
        context.coarseGridRetry = step.coarseRetry
        return context
    }
}
