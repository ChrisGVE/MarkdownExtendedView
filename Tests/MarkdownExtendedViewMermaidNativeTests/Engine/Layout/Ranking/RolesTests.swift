// RolesTests.swift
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

final class RolesTests: XCTestCase {

    /// A chain from A to E with an edge back from D to B, and B and C in a subgraph.
    private func loopGraph() -> Graph {
        var graph = Graph()
        for id in ["A", "B", "C", "D", "E"] { graph.ensureNode(id) }
        graph.edges = [("A", "B"), ("B", "C"), ("C", "D"), ("D", "B"), ("D", "E")].map {
            RankingFixtures.edge($0, $1)
        }
        graph.edges[1].label = "yes"
        graph.edges[3].label = "loop"
        graph.edges[4].startLabel = "start"
        graph.subgraphs = [Subgraph(id: "Loop", label: "Loop", nodes: ["B", "C"])]
        return graph
    }

    func testCycleAndBackEdges() throws {
        let roles = try FlowchartRoles.classifyEdgeRoles(loopGraph())
        XCTAssertEqual(roles.map(\.isCycleEdge), [false, true, true, true, false])
        XCTAssertEqual(roles.map(\.isBackEdge), [false, false, false, true, false])
    }

    func testSubgraphBoundariesAndLabels() throws {
        let roles = try FlowchartRoles.classifyEdgeRoles(loopGraph())
        XCTAssertEqual(roles.map(\.crossesSubgraphBoundary), [true, false, true, true, false])
        XCTAssertEqual(roles.map(\.hasCenterLabel), [false, true, false, true, false])
        XCTAssertEqual(roles.map(\.hasEndpointLabel), [false, false, false, false, true])
    }

    func testGraphWithoutEdgesHasNoRoles() throws {
        XCTAssertEqual(try FlowchartRoles.classifyEdgeRoles(Graph()), [])
    }

    private struct RoleCase: Decodable {
        var name: String
        var graph: RankingFixtures.RecordedGraph
        /// The five properties of each role as `0` and `1`, in the order they are declared.
        var roles: [String]
    }

    func testRolesMatchTheRustRenderer() throws {
        let cases = try RankingFixtures.cases(RoleCase.self, "edge-roles")
        XCTAssertGreaterThan(cases.count, 70)
        for entry in cases {
            let roles = try FlowchartRoles.classifyEdgeRoles(entry.graph.graph()).map { role in
                [
                    role.isCycleEdge, role.isBackEdge, role.crossesSubgraphBoundary,
                    role.hasCenterLabel, role.hasEndpointLabel,
                ].map { $0 ? "1" : "0" }.joined()
            }
            XCTAssertEqual(roles, entry.roles, entry.name)
        }
    }
}
