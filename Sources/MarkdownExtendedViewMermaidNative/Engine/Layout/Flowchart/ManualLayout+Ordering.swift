// ManualLayout+Ordering.swift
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

extension ManualLayout {

    /// Collects what decides the order of nodes inside their ranks.
    ///
    /// An edge that passes over a rank gets a placeholder there, so that it counts
    /// when the crossings between that rank and its neighbours are reduced.
    struct RankOrdering {
        /// Numbers of the nodes, then of the placeholders.
        private(set) var numbering: NodeNumbering
        /// The edges, cut into pieces from rank to rank.
        private(set) var links: [NumberedEdge] = []
        /// The nodes and placeholders of each rank.
        private var rankNodes: [[Int]]

        private let ranks: [Int]
        private let sourceOrder: [String: Int]
        /// The order of each number, for sorting a rank before crossings are reduced.
        private var orders: [Int]
        /// How many ids have an order, those of nodes placed elsewhere included.
        private var orderCount: Int
        private var placeholderCount = 0

        /// Begin with the nodes of `numbering`, whose ranks `ranks` holds by number.
        init(ranks: [Int], nodeOrder: [String: Int], numbering: NodeNumbering) {
            self.ranks = ranks
            self.numbering = numbering
            sourceOrder = nodeOrder
            orders = numbering.ids.map { nodeOrder[$0] ?? .max }
            orderCount = nodeOrder.count
            rankNodes = Array(repeating: [], count: (ranks.max() ?? 0) + 1)
            for (node, rank) in ranks.enumerated() { rankNodes[rank].append(node) }
        }

        /// Add the edges between numbered nodes, with the placeholders they need.
        mutating func addEdges(_ edges: [Edge]) throws {
            for edge in edges.compactMap(numbering.numberedEdge) {
                try Task.checkCancellation()
                var previous = edge.from
                // An edge to the next rank, or to one that is not lower, stays whole.
                for rank in stride(from: ranks[edge.from] + 1, to: ranks[edge.to], by: 1) {
                    let placeholder = try addPlaceholder(rank: rank)
                    links.append(NumberedEdge(from: previous, to: placeholder))
                    previous = placeholder
                }
                links.append(NumberedEdge(from: previous, to: edge.to))
            }
        }

        /// The nodes and placeholders of each rank, ordered to reduce crossings.
        func orderedRanks(passes: Int) throws -> [[Int]] {
            var ordered = rankNodes.map { bucket in
                bucket.enumerated()
                    .sorted { (orders[$0.element], $0.offset) < (orders[$1.element], $1.offset) }
                    .map(\.element)
            }
            try Ranking.orderRankNodes(&ordered, links: links, nodeOrder: orders, passes: passes)
            return ordered
        }

        /// Add a placeholder to `rank` and return its number.
        ///
        /// A node of the source can have the id of a placeholder. The two are then
        /// one entry, which takes the order of the placeholder.
        ///
        /// Throws `MermaidError.tooLarge` above `Limits.maxPlaceholders`.
        private mutating func addPlaceholder(rank: Int) throws -> Int {
            guard placeholderCount < Limits.maxPlaceholders else { throw MermaidError.tooLarge }
            let id = "__dummy_\(placeholderCount)__"
            placeholderCount += 1
            let number = numbering.number(for: id)
            if number < orders.count {
                orders[number] = orderCount
            } else {
                orders.append(orderCount)
            }
            if sourceOrder[id] == nil { orderCount += 1 }
            rankNodes[rank].append(number)
            return number
        }
    }
}
