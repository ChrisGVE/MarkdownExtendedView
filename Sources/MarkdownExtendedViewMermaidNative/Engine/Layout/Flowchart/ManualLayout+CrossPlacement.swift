// ManualLayout+CrossPlacement.swift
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

    /// Moves the nodes of each rank across the direction of the graph.
    ///
    /// Each pass visits the ranks downwards and back up. A node is drawn towards the
    /// middle of its neighbours in the rank visited before, and pushed on when it
    /// would come too close to the node next to it.
    struct CrossPlacement {
        /// The centre of every node, by number; `nil` for a placeholder.
        private(set) var centers: [Float?]

        private let rankNodes: [[Int]]
        private let adjacency: NodeAdjacency
        /// Half of each node's size across the direction.
        private let halves: [Float]
        private let nodeSpacing: Float

        /// `nodes` holds the measured nodes by number, and `nil` for placeholders.
        init(
            rankNodes: [[Int]], links: [NumberedEdge], nodes: [NodeLayout?], isHorizontal: Bool,
            nodeSpacing: Float
        ) {
            self.rankNodes = rankNodes
            self.nodeSpacing = nodeSpacing
            adjacency = NodeAdjacency(nodeCount: nodes.count, links: links)
            halves = nodes.map { node in
                node.map { (isHorizontal ? $0.height : $0.width) / 2 } ?? 0
            }
            centers = Array(repeating: nil, count: nodes.count)
            for bucket in rankNodes {
                for (index, number) in bucket.enumerated() {
                    guard let node = nodes[number] else { continue }
                    let center = (isHorizontal ? node.y : node.x) + halves[number]
                    // The small step keeps nodes at the same place in their order.
                    centers[number] = center + Float(index) * 0.01
                }
            }
        }

        mutating func placeRanks(passes: Int) throws {
            for _ in 0..<max(passes, 1) {
                try Task.checkCancellation()
                for bucket in rankNodes { place(bucket, neighbors: adjacency.incoming) }
                for bucket in rankNodes.reversed() { place(bucket, neighbors: adjacency.outgoing) }
            }
        }

        private mutating func place(_ bucket: [Int], neighbors: [[Int]]) {
            var entries: [(node: Int, desired: Float, index: Int)] = []
            for (index, node) in bucket.enumerated() {
                guard let current = centers[node] else { continue }
                var desired = current
                if let middle = middleCenter(of: neighbors[node]) {
                    desired = middle * 0.85 + current * 0.15
                }
                entries.append((node, desired, index))
            }
            guard !entries.isEmpty else { return }
            entries.sort { ($0.desired, $0.index) < ($1.desired, $1.index) }

            let placed = spacedCenters(entries.map { ($0.desired, halves[$0.node]) })
            // Keep the rank where it wanted to be on average.
            let count = Float(entries.count)
            let shift = entries.reduce(0) { $0 + $1.desired } / count - placed.reduce(0, +) / count
            for (entry, center) in zip(entries, placed) {
                centers[entry.node] = center + shift
            }
        }

        /// The centres moved forward where two nodes would be closer than allowed.
        private func spacedCenters(_ entries: [(desired: Float, half: Float)]) -> [Float] {
            var placed: [Float] = []
            var previous: (center: Float, half: Float)?
            for (desired, half) in entries {
                var center = desired
                if let previous {
                    let least = previous.center + previous.half + half + nodeSpacing
                    if desired < least { center = least }
                }
                placed.append(center)
                previous = (center, half)
            }
            return placed
        }

        /// The middle one of the neighbours' centres, or the mean of the middle two.
        private func middleCenter(of neighbors: [Int]) -> Float? {
            let sorted = neighbors.compactMap { centers[$0] }.sorted()
            guard !sorted.isEmpty else { return nil }
            let middle = sorted.count / 2
            if sorted.count % 2 == 1 { return sorted[middle] }
            return (sorted[middle - 1] + sorted[middle]) * 0.5
        }
    }
}
