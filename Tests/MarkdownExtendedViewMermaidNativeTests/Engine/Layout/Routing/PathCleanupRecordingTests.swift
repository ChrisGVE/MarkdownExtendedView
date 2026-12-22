// PathCleanupRecordingTests.swift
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

/// Compares the path cleanup with recorded passes of the Rust renderer. All
/// comparisons are exact, as in `RoutingRecordingTests`.
final class PathCleanupRecordingTests: XCTestCase {
    func testDiagrams() throws {
        try assertCleanup("diagrams")
    }

    func testRoutedScenes() throws {
        try assertCleanup("scenes")
    }

    func testPathsWithNeedlessTurns() throws {
        try assertCleanup("cleanup")
    }

    private func assertCleanup(_ name: String) throws {
        for scene in try RoutingRecordings.scenes(name) {
            var pass = 0
            try CleanupReplay.run(scene) { name, paths, expected in
                XCTAssertEqual(paths, expected, "\(scene.name), pass \(pass) (\(name))")
                pass += 1
            }
        }
    }
}

/// Repeats the recorded passes of the path cleanup of one diagram.
struct CleanupReplay {
    /// Run every pass and call `check` with its name, the paths and those recorded.
    static func run(
        _ scene: RecordedScene, check: (String, _ paths: [[LayoutPoint]], _ expected: [[LayoutPoint]]) -> Void
    ) throws {
        let graph = try scene.graph()
        let nodes = try scene.nodeLayouts()
        let config = scene.layoutConfig()
        var expected: [[LayoutPoint]] = Array(repeating: [], count: scene.edges.count)
        var paths = expected
        for step in scene.cleanup {
            for change in step.changes ?? [] {
                expected[change.index] = RoutingRecordings.points(change.path)
            }
            switch step.pass {
            case "start":
                paths = expected
            case "crossings":
                try PathCleanup.reduceOrthogonalPathCrossings(
                    graph: graph, nodes: nodes, routedPoints: &paths, config: config
                )
            case "overlaps":
                try PathCleanup.deoverlapFlowchartPaths(
                    graph: graph, nodes: nodes, routedPoints: &paths, config: config
                )
            case "rectangles":
                try PathCleanup.simplifyFlowchartDetourRectangles(
                    graph: graph, nodes: nodes, routedPoints: &paths
                )
            case "oscillations":
                PathCleanup.simplifyFlowchartAxisOscillations(&paths)
            case "detours":
                try PathCleanup.detourFlowchartPathsAroundNonEndpointNodes(
                    graph: graph, nodes: nodes, routedPoints: &paths, config: config
                )
            default:
                XCTFail("unknown pass \(step.pass)")
            }
            check(step.pass, paths, expected)
        }
    }
}
