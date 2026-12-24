// RankingOrder.swift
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

extension Ranking {

    /// Reorder the nodes inside each rank to reduce edge crossings.
    ///
    /// Each pass sweeps down the ranks and back up. A rank is sorted by the median
    /// position of each node's neighbours, and then neighbouring nodes are swapped
    /// while that removes crossings. `nodeOrder` holds the source position of every
    /// node, and settles what the crossings leave open.
    static func orderRankNodes(
        _ rankNodes: inout [[Int]], links: [NumberedEdge], nodeOrder: [Int], passes: Int
    ) throws {
        guard rankNodes.count > 1 else { return }
        let adjacency = NodeAdjacency(nodeCount: nodeOrder.count, links: links)
        var positions = RankPositionTable(nodeCount: nodeOrder.count)
        positions.update(from: rankNodes)
        // A node whose id is that of a placeholder can be in several ranks. It counts
        // where it stands last, so ordering another rank does not move it.
        var lastRanks = Array(repeating: 0, count: nodeOrder.count)
        for (rank, bucket) in rankNodes.enumerated() {
            for node in bucket { lastRanks[node] = rank }
        }

        func reorder(rank: Int, neighbors: [[Int]]) throws {
            guard rankNodes[rank].count > 1 else { return }
            try Task.checkCancellation()
            sortByMedian(&rankNodes[rank], neighbors: neighbors, positions: positions)
            try transposeBucket(
                &rankNodes[rank], neighbors: neighbors, positions: positions, nodeOrder: nodeOrder
            )
            positions.update(from: rankNodes[rank]) { lastRanks[$0] == rank }
        }

        for _ in 0..<max(passes, 1) {
            for rank in 1..<rankNodes.count {
                try reorder(rank: rank, neighbors: adjacency.incoming)
            }
            for rank in (0..<(rankNodes.count - 1)).reversed() {
                try reorder(rank: rank, neighbors: adjacency.outgoing)
            }
        }
    }

    /// The middle one of the neighbours' positions, or the mean of the middle two.
    ///
    /// A node without a placed neighbour stays at `currentPosition`.
    static func medianPosition(
        neighbors: [Int], positions: RankPositionTable, currentPosition: Int
    ) -> Float {
        let sorted = positions.sorted(neighbors)
        guard !sorted.isEmpty else { return Float(currentPosition) }
        let middle = sorted.count / 2
        if sorted.count % 2 == 1 { return Float(sorted[middle]) }
        return (Float(sorted[middle - 1]) + Float(sorted[middle])) * 0.5
    }

    private static func sortByMedian(
        _ bucket: inout [Int], neighbors: [[Int]], positions: RankPositionTable
    ) {
        // A node whose id is that of a placeholder can be in a rank twice. Both
        // entries then count from the later one.
        let currentPositions = Dictionary(
            bucket.enumerated().map { ($0.element, $0.offset) }, uniquingKeysWith: { $1 }
        )
        let entries = bucket.enumerated().map { index, node in
            let current = currentPositions[node] ?? index
            let median = medianPosition(
                neighbors: neighbors[node], positions: positions, currentPosition: current
            )
            return (node: node, key: (median, current, index))
        }
        bucket = entries.sorted { $0.key < $1.key }.map(\.node)
    }

    /// Swap neighbouring nodes until no swap removes a crossing.
    ///
    /// Each swap puts one pair of nodes in its preferred order and leaves every
    /// other pair as it was, so the loop ends.
    private static func transposeBucket(
        _ bucket: inout [Int], neighbors: [[Int]], positions: RankPositionTable, nodeOrder: [Int]
    ) throws {
        var neighborPositions = bucket.map { positions.sorted(neighbors[$0]) }
        var hasImproved = true
        while hasImproved {
            try Task.checkCancellation()
            hasImproved = false
            for index in 0..<(bucket.count - 1) {
                let crossings = pairCrossings(neighborPositions[index], neighborPositions[index + 1])
                let shouldSwap = crossings.kept == crossings.swapped
                    ? nodeOrder[bucket[index]] > nodeOrder[bucket[index + 1]]
                    : crossings.swapped < crossings.kept
                if shouldSwap {
                    bucket.swapAt(index, index + 1)
                    neighborPositions.swapAt(index, index + 1)
                    hasImproved = true
                }
            }
        }
    }

    /// Crossings between the edges of two nodes side by side, given the positions
    /// of their neighbours: as they stand, and with the two nodes swapped.
    private static func pairCrossings(_ left: [Int], _ right: [Int]) -> (kept: Int, swapped: Int) {
        var kept = 0
        var swapped = 0
        for leftPosition in left {
            for rightPosition in right {
                if leftPosition > rightPosition {
                    kept += 1
                } else if rightPosition > leftPosition {
                    swapped += 1
                }
            }
        }
        return (kept, swapped)
    }
}

/// The position of every node inside its rank.
struct RankPositionTable {
    /// Positions by node number; `nil` for a node in no rank.
    private var positions: [Int?]

    init(nodeCount: Int) {
        positions = Array(repeating: nil, count: nodeCount)
    }

    mutating func update(from rankNodes: [[Int]]) {
        for bucket in rankNodes {
            for (index, node) in bucket.enumerated() { positions[node] = index }
        }
    }

    /// Take the positions of one rank anew, for those of its nodes that count there.
    mutating func update(from bucket: [Int], where counts: (Int) -> Bool) {
        for (index, node) in bucket.enumerated() where counts(node) { positions[node] = index }
    }

    /// The positions of those of `nodes` that have one, in increasing order.
    func sorted(_ nodes: [Int]) -> [Int] {
        nodes.compactMap { positions[$0] }.sorted()
    }
}
