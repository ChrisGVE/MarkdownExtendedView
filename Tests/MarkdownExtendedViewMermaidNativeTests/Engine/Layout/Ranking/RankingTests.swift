// RankingTests.swift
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

final class RankingTests: XCTestCase {
    private let edge = { RankingFixtures.edge($0, $1) }

    private func ranks(
        _ nodeIds: [String], _ edges: [Edge], order: [String: Int] = [:]
    ) throws -> [String: Int] {
        try Ranking.computeRanksSubset(nodeIds: nodeIds, edges: edges, nodeOrder: order)
    }

    func testChainRanksFollowTheEdges() throws {
        let ranks = try ranks(["A", "B", "C"], [edge("A", "B"), edge("B", "C")])
        XCTAssertEqual(ranks, ["A": 0, "B": 1, "C": 2])
    }

    func testDiamondRanksUseTheLongestPath() throws {
        let edges = [edge("A", "B"), edge("A", "C"), edge("B", "D"), edge("C", "D")]
        let ranks = try ranks(["A", "B", "C", "D"], edges)
        XCTAssertEqual(ranks, ["A": 0, "B": 1, "C": 1, "D": 2])
    }

    func testCycleIsRankedInSourceOrder() throws {
        let ranks = try ranks(["A", "B", "C"], [edge("A", "B"), edge("B", "C"), edge("C", "A")])
        XCTAssertEqual(ranks, ["A": 0, "B": 1, "C": 2])
    }

    func testNodeAfterACycleRanksBelowAllOfIt() throws {
        let edges = [edge("A", "B"), edge("B", "C"), edge("C", "A"), edge("C", "D")]
        let ranks = try ranks(["A", "B", "C", "D"], edges)
        let cycleMax = try XCTUnwrap(["A", "B", "C"].compactMap { ranks[$0] }.max())
        XCTAssertEqual(cycleMax, 2)
        XCTAssertEqual(ranks["D"], cycleMax + 1)
    }

    func testCycleRanksBetweenItsEntryAndExit() throws {
        let edges = [edge("S", "A"), edge("A", "B"), edge("B", "A"), edge("B", "T")]
        try assertCycleIsBetweenEntryAndExit(ranks(["S", "A", "B", "T"], edges))
    }

    func testCycleRanksBetweenItsEntryAndExitWhenItsOrderIsReversed() throws {
        let edges = [edge("S", "B"), edge("A", "B"), edge("B", "A"), edge("A", "T")]
        try assertCycleIsBetweenEntryAndExit(ranks(["S", "B", "A", "T"], edges))
    }

    private func assertCycleIsBetweenEntryAndExit(_ ranks: [String: Int]) throws {
        let cycle = ["A", "B"].compactMap { ranks[$0] }
        XCTAssertGreaterThan(try XCTUnwrap(cycle.min()), try XCTUnwrap(ranks["S"]))
        XCTAssertGreaterThan(try XCTUnwrap(ranks["T"]), try XCTUnwrap(cycle.max()))
    }

    func testNodeWithoutEdgesHasRankZero() throws {
        XCTAssertEqual(try ranks(["A", "B", "C"], [edge("A", "B")]), ["A": 0, "B": 1, "C": 0])
    }

    func testEdgesToOtherNodesAreIgnored() throws {
        XCTAssertEqual(try ranks(["A", "B"], [edge("X", "A"), edge("A", "X")]), ["A": 0, "B": 0])
        XCTAssertEqual(try ranks([], [edge("X", "A")]), [:])
    }

    /// The Rust renderer picks one of these nodes at random when a cycle leaves only
    /// equal order keys. Here the first id by its bytes is always taken.
    func testEqualOrderKeysInACycleAreSettledByTheId() throws {
        let edges = [edge("b", "a"), edge("a", "Z"), edge("Z", "b")]
        let ranks = try ranks(["b", "a", "Z"], edges, order: ["a": 7, "b": 7, "Z": 7])
        XCTAssertEqual(ranks, ["Z": 0, "b": 1, "a": 2])
    }

    func testLongChainAndLongCycleDoNotOverflowTheStack() throws {
        let ids = (0..<20_000).map { "n\($0)" }
        let chain = zip(ids, ids.dropFirst()).map { edge($0, $1) }
        XCTAssertEqual(try ranks(ids, chain)["n19999"], 19_999)
        XCTAssertEqual(try ranks(ids, chain + [edge("n19999", "n0")])["n19999"], 19_999)
    }

    func testRankingStopsWhenItsTaskIsCancelled() async {
        let edges = [edge("A", "B"), edge("B", "A")]
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try Ranking.computeRanksSubset(nodeIds: ["A", "B"], edges: edges, nodeOrder: [:])
        }
        let result = await task.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError) }
    }

    // MARK: Edges that count

    func testDottedEdgesDoNotCountWhenTheOthersReachEnoughNodes() {
        let solid = [edge("A", "B"), edge("B", "C"), edge("C", "D")]
        let edges = solid + [RankingFixtures.edge("A", "D", style: .dotted)]
        let nodeIds = ["A", "B", "C", "D"]
        XCTAssertEqual(
            Ranking.rankEdgesForManualLayout(kind: .flowchart, nodeIds: nodeIds, edges: edges), solid
        )
        XCTAssertEqual(
            Ranking.rankEdgesForManualLayout(kind: .class, nodeIds: nodeIds, edges: edges), edges
        )
    }

    func testDottedEdgesCountWhenTheOthersReachTooFewNodes() {
        let dotted = [("C", "D"), ("D", "E"), ("E", "C")].map {
            RankingFixtures.edge($0, $1, style: .dotted)
        }
        let edges = [edge("A", "B")] + dotted
        XCTAssertEqual(
            Ranking.rankEdgesForManualLayout(
                kind: .flowchart, nodeIds: ["A", "B", "C", "D", "E"], edges: edges
            ),
            edges
        )
    }

    // MARK: Recorded calls

    private struct RankCase: Decodable {
        var name: String
        var nodeIds: [String]
        var edges: [[String]]
        var nodeOrder: [String: Int]
        var ranks: [String: Int]
    }

    func testRanksMatchTheRustRenderer() throws {
        let cases = try RankingFixtures.cases(RankCase.self, "ranks")
        XCTAssertGreaterThan(cases.count, 200)
        for entry in cases {
            let edges = entry.edges.map { edge($0[0], $0[1]) }
            XCTAssertEqual(
                try ranks(entry.nodeIds, edges, order: entry.nodeOrder), entry.ranks, entry.name
            )
        }
    }
}
