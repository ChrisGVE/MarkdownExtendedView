// RankPositionsTests.swift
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

final class RankPositionsTests: XCTestCase {

    func testNodesOfARankKeepTheOrderTheyAreListedIn() throws {
        var nodes = SortedMap<String, NodeLayout>()
        for id in ["A", "B"] { nodes[id] = RankingFixtures.node(id) }
        RankPositions.assignPositions(
            nodeIds: ["B", "A"], ranks: ["A": 0, "B": 0], direction: .topDown,
            config: LayoutConfig(), nodes: &nodes, origin: LayoutPoint(x: 0, y: 0)
        )
        XCTAssertEqual(nodes["B"]?.x, 0)
        XCTAssertEqual(nodes["A"]?.x, 110)
        XCTAssertEqual(nodes["A"]?.y, 0)
    }

    private struct PositionCase: Decodable {
        var name: String
        var nodeIds: [String]
        var ranks: [String: Int]
        var direction: String
        var config: RankingFixtures.RecordedConfig
        var origin: RankingFixtures.Point
        var before: [RankingFixtures.RecordedNode]
        var after: [RankingFixtures.RecordedNode]
    }

    func testPositionsMatchTheRustRenderer() throws {
        let cases = try RankingFixtures.cases(PositionCase.self, "rank-positions")
        XCTAssertGreaterThan(cases.count, 60)
        for entry in cases {
            var nodes = RankingFixtures.nodes(entry.before)
            RankPositions.assignPositions(
                nodeIds: entry.nodeIds, ranks: entry.ranks,
                direction: try RankingFixtures.value(
                    entry.direction, of: RankingFixtures.directions
                ),
                config: entry.config.config, nodes: &nodes,
                origin: LayoutPoint(x: entry.origin.x, y: entry.origin.y)
            )
            XCTAssertEqual(nodes, RankingFixtures.nodes(entry.after), entry.name)
        }
    }
}
