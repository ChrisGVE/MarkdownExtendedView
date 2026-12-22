// RoutingRecordingTests.swift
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

/// Compares the edge router with recorded calls of the Rust renderer. All comparisons
/// are exact: both sides use only the four operations and square roots on 32-bit
/// numbers.
final class RoutingRecordingTests: XCTestCase {
    func testObstaclesOfDiagrams() throws {
        for scene in try RoutingRecordings.scenes("diagrams") + RoutingRecordings.scenes("scenes") {
            let nodes = try scene.nodeLayouts()
            let subgraphs = scene.subgraphLayouts()
            XCTAssertEqual(
                Routing.buildObstacles(nodes: nodes, subgraphs: subgraphs, config: scene.layoutConfig()),
                scene.obstacles.map(\.obstacle), scene.name
            )
            XCTAssertEqual(
                Routing.buildLabelObstacles(nodes: nodes, subgraphs: subgraphs),
                scene.labelObstacles.map(\.obstacle), scene.name
            )
        }
    }

    func testRoutesOfDiagrams() throws {
        let scenes = try RoutingRecordings.scenes("diagrams")
        XCTAssertEqual(scenes.count, 16)
        try assertRoutes(scenes)
    }

    func testRoutesOfGeneratedScenes() throws {
        try assertRoutes(RoutingRecordings.scenes("scenes"))
    }

    private func assertRoutes(_ scenes: [RecordedScene]) throws {
        for scene in scenes {
            var replay = try RouteReplay(scene)
            // Diagrams of a few nodes are routed without occupancy and without a grid.
            if scene.gridRouter && scene.occupancyCell != nil {
                XCTAssertEqual(replay.grid != nil, scene.hasGrid, scene.name)
            }
            for (index, step) in scene.steps.enumerated() {
                let path = try replay.route(step)
                XCTAssertEqual(path, RoutingRecordings.points(step.result), "\(scene.name), call \(index)")
            }
        }
    }
}
