// RankingOrderTests.swift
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

final class RankingOrderTests: XCTestCase {

    /// Orders ranks given by id.
    private func orderRankNodes(
        _ rankNodes: [[String]], edges: [[String]], nodeOrder: [String: Int], passes: Int
    ) throws -> [[String]] {
        let numbering = NodeNumbering(rankNodes.joined())
        var numbered = rankNodes.map { $0.compactMap { numbering[$0] } }
        try Ranking.orderRankNodes(
            &numbered,
            links: edges.compactMap {
                numbering.numberedEdge(for: RankingFixtures.edge($0[0], $0[1]))
            },
            nodeOrder: numbering.ids.map { nodeOrder[$0] ?? .max }, passes: passes
        )
        return numbered.map { $0.map { numbering.ids[$0] } }
    }

    func testNodeWithoutNeighborsKeepsItsPosition() {
        let positions = RankPositionTable(nodeCount: 1)
        XCTAssertEqual(
            Ranking.medianPosition(neighbors: [], positions: positions, currentPosition: 3), 3
        )
        XCTAssertEqual(
            Ranking.medianPosition(neighbors: [0], positions: positions, currentPosition: 4), 4
        )
    }

    func testMedianIsTheMiddlePosition() {
        var positions = RankPositionTable(nodeCount: 10)
        positions.update(from: [Array(0..<10)])
        XCTAssertEqual(
            Ranking.medianPosition(neighbors: [9, 1, 5], positions: positions, currentPosition: 0), 5
        )
        XCTAssertEqual(
            Ranking.medianPosition(neighbors: [9, 1, 5, 4], positions: positions, currentPosition: 0),
            4.5
        )
    }

    func testOrderingRemovesCrossings() throws {
        let ordered = try orderRankNodes(
            [["A", "B", "C"], ["F", "D", "E"]], edges: [["A", "D"], ["B", "E"], ["C", "F"]],
            nodeOrder: [:], passes: 3
        )
        XCTAssertEqual(ordered[1], ["D", "E", "F"])
    }

    func testEqualCrossingsAreSettledBySourceOrder() throws {
        let ordered = try orderRankNodes(
            [["A"], ["C", "B"]], edges: [["A", "B"], ["A", "C"]],
            nodeOrder: ["A": 0, "B": 1, "C": 2], passes: 1
        )
        XCTAssertEqual(ordered, [["A"], ["B", "C"]])
    }

    private struct OrderCase: Decodable {
        var name: String
        var before: [[String]]
        var edges: [[String]]
        var nodeOrder: [String: Int]
        var passes: Int
        var after: [[String]]
    }

    func testOrdersMatchTheRustRenderer() throws {
        let cases = try RankingFixtures.cases(OrderCase.self, "rank-orders")
        XCTAssertGreaterThan(cases.count, 70)
        for entry in cases {
            let ordered = try orderRankNodes(
                entry.before, edges: entry.edges, nodeOrder: entry.nodeOrder, passes: entry.passes
            )
            XCTAssertEqual(ordered, entry.after, entry.name)
        }
    }
}
