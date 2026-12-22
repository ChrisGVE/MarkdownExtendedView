// PathCleanupTests.swift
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

/// The unit tests that the Rust renderer has for its path cleanup, and its limits.
final class PathCleanupTests: XCTestCase {
    private func points(_ numbers: Float...) -> [LayoutPoint] { RoutingRecordings.points(numbers) }

    // MARK: Tests of the Rust renderer

    func testCollapsedRunsHaveNoBacktracking() {
        let path = points(10, 10, 10, 20, 10, 32, 10, 24, 10, 32, 10, 24, 50, 24, 50, 18)
        XCTAssertEqual(PathCleanup.collapseAxisAlignedRuns(path), points(10, 10, 10, 24, 50, 24, 50, 18))
    }

    func testVerticalJitterIsStraightened() throws {
        let collapsed = try XCTUnwrap(
            PathCleanup.collapseNearAxisAlignedPath(points(20, 10, 20, 18, 20.4, 25, 20.2, 40))
        )
        XCTAssertEqual(collapsed.count, 2)
        XCTAssertEqual(collapsed[0].x, collapsed[1].x, accuracy: 1e-3)
        XCTAssertEqual(collapsed[0].y, 10, accuracy: 1e-3)
        XCTAssertEqual(collapsed[1].y, 40, accuracy: 1e-3)
    }

    // MARK: Single steps

    func testHorizontalJitterIsStraightened() {
        XCTAssertEqual(
            PathCleanup.collapseNearAxisAlignedPath(points(10, 20, 18, 20, 25, 20.5, 40, 20)),
            points(10, 20.25, 40, 20.25)
        )
        XCTAssertNil(PathCleanup.collapseNearAxisAlignedPath(points(0, 0, 0.5, 0.5, 1, 1)))
    }

    func testRectangleCandidatesNeedAlternatingSegments() {
        let twoInARow = points(0, 0, 0, 10, 0, 20, 10, 20, 10, 30, 20, 30)
        XCTAssertEqual(PathCleanup.detourRectangleCandidates(twoInARow), [])
        XCTAssertEqual(PathCleanup.shoulderCandidates(twoInARow), [])
    }

    func testBumpMovesOnlyAlignedSegments() {
        let path = points(0, 0, 0, 20, 30, 20, 40, 35)
        // The second point of a path always stays, even in the middle of a run.
        XCTAssertEqual(
            PathCleanup.bumpOrthogonalSegment(path, at: 1, by: 5),
            points(0, 0, 0, 20, 0, 25, 30, 25, 30, 20, 40, 35)
        )
        XCTAssertNil(PathCleanup.bumpOrthogonalSegment(path, at: 2, by: 5))
        XCTAssertNil(PathCleanup.bumpOrthogonalSegment(path, at: 3, by: 5))
    }

    func testHitsSkipEndpointsHiddenNodesAndSubgraphAnchors() {
        var nodes = SortedMap<String, NodeLayout>()
        let box = LayoutRect(x: 10, y: -5, width: 10, height: 10)
        nodes["hidden"] = RoutingRecordings.node("hidden", box, hidden: true)
        nodes["anchor"] = RoutingRecordings.node("anchor", box, anchorSubgraph: 0)
        nodes["end"] = RoutingRecordings.node("end", box)
        let path = points(0, 0, 40, 0)
        XCTAssertFalse(PathCleanup.pathHitsNonEndpointNodes(path, fromId: "start", toId: "end", nodes: nodes))
        XCTAssertTrue(PathCleanup.pathHitsNonEndpointNodes(path, fromId: "start", toId: "other", nodes: nodes))
    }

    // MARK: Limits

    func testPassesStopWhenCancelled() async {
        var graph = Graph()
        graph.edges = [RoutingRecordings.edge(from: "a", to: "b"), RoutingRecordings.edge(from: "a", to: "b")]
        let config = LayoutConfig()
        let nodes = SortedMap<String, NodeLayout>()
        let path = points(0, 0, 0, 50)
        let passes: [(inout [[LayoutPoint]]) throws -> Void] = [
            {
                try PathCleanup.reduceOrthogonalPathCrossings(
                    graph: graph, nodes: nodes, routedPoints: &$0, config: config
                )
            },
            { try PathCleanup.deoverlapFlowchartPaths(graph: graph, nodes: nodes, routedPoints: &$0, config: config) },
            { try PathCleanup.simplifyFlowchartDetourRectangles(graph: graph, nodes: nodes, routedPoints: &$0) },
            {
                try PathCleanup.detourFlowchartPathsAroundNonEndpointNodes(
                    graph: graph, nodes: nodes, routedPoints: &$0, config: config
                )
            },
        ]
        let task = Task { () -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return passes.filter { pass in
                var paths = [path, path]
                do {
                    try pass(&paths)
                    return false
                } catch {
                    return error is CancellationError
                }
            }.count
        }
        let stopped = await task.value
        XCTAssertEqual(stopped, passes.count)
    }
}
