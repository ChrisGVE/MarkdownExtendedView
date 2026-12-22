// SubgraphTree.swift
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
/// Which subgraph lies in which, found from their members alone.
///
/// A subgraph lies in the smallest one that has all of its members and at least one
/// more. Subgraphs with the same members are not nested in each other.
struct SubgraphTree: Equatable {
    /// The subgraph around each one, by index into `Graph.subgraphs`.
    let parents: [Int?]
    /// The subgraphs directly inside each one.
    let children: [[Int]]
    /// The subgraphs that lie in no other one.
    let topLevel: [Int]

    /// Build the tree of the subgraphs of `graph`.
    init(_ graph: Graph) throws {
        let sets = Self.memberSets(of: graph)
        let bySize = sets.indices.sorted {
            (sets[$0].count, $0) < (sets[$1].count, $1)
        }
        var parents = [Int?](repeating: nil, count: sets.count)
        var children = [[Int]](repeating: [], count: sets.count)
        for (position, index) in bySize.enumerated() {
            try Task.checkCancellation()
            let set = sets[index]
            let parent = bySize[(position + 1)...].first {
                sets[$0].count > set.count && set.isSubset(of: sets[$0])
            }
            guard let parent else { continue }
            parents[index] = parent
            children[parent].append(index)
        }
        self.parents = parents
        self.children = children
        topLevel = parents.indices.filter { parents[$0] == nil }
    }

    /// The members of every subgraph, as numbers that stand for their ids.
    static func memberSets(of graph: Graph) -> [Set<Int>] {
        var numbering = NodeNumbering([])
        return graph.subgraphs.map { subgraph in
            Set(subgraph.nodes.map { numbering.number(for: $0) })
        }
    }

    /// The subgraphs of `graph` that lie in no other one, by index.
    static func topLevelSubgraphIndices(_ graph: Graph) throws -> [Int] {
        try SubgraphTree(graph).topLevel
    }

    /// Whether neither subgraph lies in the other.
    func areSiblings(_ first: Int, _ second: Int) -> Bool {
        first != second && !isAncestor(first, of: second) && !isAncestor(second, of: first)
    }

    private func isAncestor(_ ancestor: Int, of descendant: Int) -> Bool {
        var current = descendant
        // A parent has more members than its child, so this ends.
        while let parent = parents[current] {
            if parent == ancestor { return true }
            current = parent
        }
        return false
    }

    /// Every subgraph, each one directly followed by all those inside it.
    func outerFirst() -> [Int] {
        var order: [Int] = []
        order.reserveCapacity(parents.count)
        var stack = Array(topLevel.reversed())
        while let index = stack.popLast() {
            order.append(index)
            stack.append(contentsOf: children[index].reversed())
        }
        return order
    }

    /// The number of subgraphs around each one.
    func depths() -> [Int] {
        var depths = [Int](repeating: 0, count: parents.count)
        for index in outerFirst() {
            if let parent = parents[index] { depths[index] = depths[parent] + 1 }
        }
        return depths
    }
}
