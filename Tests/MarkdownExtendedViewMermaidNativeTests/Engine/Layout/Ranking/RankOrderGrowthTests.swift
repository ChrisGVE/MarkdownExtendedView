// RankOrderGrowthTests.swift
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

final class RankOrderGrowthTests: XCTestCase {

    /// Orders ranks of three nodes, each linked crosswise to the next.
    private func order(ranks: Int) throws {
        var rankNodes = (0..<ranks).map { rank in (0..<3).map { rank * 3 + $0 } }
        let links = (3..<(ranks * 3)).map { node in
            NumberedEdge(from: node - 3, to: node - node % 3 + (2 - node % 3))
        }
        try Ranking.orderRankNodes(
            &rankNodes, links: links, nodeOrder: Array(0..<(ranks * 3)), passes: 2
        )
    }

    func testTimeGrowsWithTheNumberOfRanks() throws {
        // A disturbed measurement gets two more chances; quadratic time fails all.
        let isLinear = try (0..<3).contains { _ in
            let times = try [500, 2_000].map { ranks in
                try ProcessorTime.seconds { try order(ranks: ranks) }
            }
            return times[1] < times[0] * 8 + 0.005
        }
        XCTAssertTrue(isLinear)
    }

    /// A node whose id is that of a placeholder can be in two ranks, and twice in one. It
    /// then counts where it stands last, whichever rank was ordered before.
    ///
    /// The expected orders are those of a table that is filled anew from all ranks after
    /// each step, which is what the Rust renderer does.
    func testNodesInSeveralPlacesCountWhereTheyStandLast() throws {
        var random = Generator(state: 0x5EED)
        var differing = 0
        for _ in 0..<400 {
            var next = 0
            var rankNodes = (0..<4).map { _ in
                (0..<Int.random(in: 1...5, using: &random)).map { _ -> Int in
                    defer { next += 1 }
                    return next
                }
            }
            for _ in 0..<3 {
                let node = Int.random(in: 0..<next, using: &random)
                rankNodes[Int.random(in: 0..<4, using: &random)].append(node)
            }
            let links = (0..<12).map { _ in
                NumberedEdge(
                    from: Int.random(in: 0..<next, using: &random),
                    to: Int.random(in: 0..<next, using: &random)
                )
            }
            let order = Array(0..<next).shuffled(using: &random)
            let expected = try orderedStepByStep(rankNodes, links: links, nodeOrder: order, passes: 3)
            var actual = rankNodes
            try Ranking.orderRankNodes(&actual, links: links, nodeOrder: order, passes: 3)
            XCTAssertEqual(actual, expected)
            if actual != rankNodes { differing += 1 }
        }
        XCTAssertGreaterThan(differing, 300)
    }

    /// The same ordering written as simply as possible, with a new table for each step.
    private func orderedStepByStep(
        _ rankNodes: [[Int]], links: [NumberedEdge], nodeOrder: [Int], passes: Int
    ) throws -> [[Int]] {
        var ranks = rankNodes
        let adjacency = NodeAdjacency(nodeCount: nodeOrder.count, links: links)
        func step(_ rank: Int, _ neighbors: [[Int]]) {
            guard ranks[rank].count > 1 else { return }
            var positions = RankPositionTable(nodeCount: nodeOrder.count)
            positions.update(from: ranks)
            ranks[rank] = Self.reordered(
                ranks[rank], neighbors: neighbors, positions: positions, nodeOrder: nodeOrder
            )
        }
        for _ in 0..<passes {
            for rank in 1..<ranks.count { step(rank, adjacency.incoming) }
            for rank in (0..<(ranks.count - 1)).reversed() { step(rank, adjacency.outgoing) }
        }
        return ranks
    }

    /// One rank sorted by the medians of its neighbours, and then by swaps of two.
    private static func reordered(
        _ bucket: [Int], neighbors: [[Int]], positions: RankPositionTable, nodeOrder: [Int]
    ) -> [Int] {
        var last: [Int: Int] = [:]
        for (index, node) in bucket.enumerated() { last[node] = index }
        var result = bucket.enumerated().map { index, node in
            (node: node, key: (Ranking.medianPosition(
                neighbors: neighbors[node], positions: positions, currentPosition: last[node] ?? index
            ), last[node] ?? index, index))
        }.sorted { $0.key < $1.key }.map(\.node)
        var hasSwapped = true
        while hasSwapped {
            hasSwapped = false
            for index in 0..<(result.count - 1) {
                let (left, right) = (result[index], result[index + 1])
                var (kept, swapped) = (0, 0)
                for a in positions.sorted(neighbors[left]) {
                    for b in positions.sorted(neighbors[right]) {
                        if a > b { kept += 1 } else if b > a { swapped += 1 }
                    }
                }
                if kept == swapped ? nodeOrder[left] > nodeOrder[right] : swapped < kept {
                    result.swapAt(index, index + 1)
                    hasSwapped = true
                }
            }
        }
        return result
    }
}

/// A small random generator that gives the same numbers in every run.
private struct Generator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
