// RankingTopoOrder.swift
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

/// Orders nodes so that edges lead forwards, as far as cycles allow.
///
/// Of the nodes that could come next, the one with the lowest order key does, and
/// among equal keys the one with the lowest number. When only cycles are left, the
/// same rule picks a node in spite of the edges that lead to it.
struct TopologyOrder {
    private let outgoing: [[Int]]
    private let orderKeys: [Int]
    /// Edges from nodes that are not placed yet, for each node.
    private var pendingEdges: [Int]
    private var isPlaced: [Bool]

    init(adjacency: NodeAdjacency, orderKeys: [Int]) {
        outgoing = adjacency.outgoing
        self.orderKeys = orderKeys
        pendingEdges = adjacency.incoming.map(\.count)
        isPlaced = Array(repeating: false, count: orderKeys.count)
    }

    /// `items` in order. Every item is asked for once, together with all the items
    /// it is connected to.
    mutating func order(_ items: [Int]) throws -> [Int] {
        if items.count == 1 { return items }
        var ready = ReadyNodes(orderKeys: orderKeys)
        for item in items where pendingEdges[item] == 0 { ready.insert(item) }

        var ordered: [Int] = []
        ordered.reserveCapacity(items.count)
        while true {
            try Task.checkCancellation()
            while let item = ready.popFirst() {
                if isPlaced[item] { continue }
                ordered.append(item)
                isPlaced[item] = true
                for next in outgoing[item] where !isPlaced[next] {
                    pendingEdges[next] = max(pendingEdges[next] - 1, 0)
                    if pendingEdges[next] == 0 { ready.insert(next) }
                }
            }
            var best: Int?
            for item in items where !isPlaced[item] {
                if let current = best, !ready.isBefore(item, current) { continue }
                best = item
            }
            guard let best else { return ordered }
            ready.insert(best)
        }
    }
}

/// Nodes waiting to be taken in the order of their keys, then of their numbers.
///
/// A binary heap: the node at index `i` comes before those at `2i + 1` and `2i + 2`.
private struct ReadyNodes {
    let orderKeys: [Int]
    private var heap: [Int] = []

    init(orderKeys: [Int]) {
        self.orderKeys = orderKeys
    }

    func isBefore(_ lhs: Int, _ rhs: Int) -> Bool {
        (orderKeys[lhs], lhs) < (orderKeys[rhs], rhs)
    }

    mutating func insert(_ node: Int) {
        var index = heap.count
        heap.append(node)
        while index > 0 {
            let parent = (index - 1) / 2
            guard isBefore(heap[index], heap[parent]) else { return }
            heap.swapAt(index, parent)
            index = parent
        }
    }

    mutating func popFirst() -> Int? {
        guard let last = heap.popLast() else { return nil }
        guard let first = heap.first else { return last }
        heap[0] = last
        var index = 0
        while true {
            var child = 2 * index + 1
            guard child < heap.count else { return first }
            if child + 1 < heap.count, isBefore(heap[child + 1], heap[child]) { child += 1 }
            guard isBefore(heap[child], heap[index]) else { return first }
            heap.swapAt(index, child)
            index = child
        }
    }
}
