// RankingSCC.swift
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

    /// The strongly connected components of a graph, by Kosaraju's algorithm.
    ///
    /// Two nodes are in one component when each can be reached from the other. The
    /// components come in the order in which their edges lead on, and hold every
    /// node reachable from `roots`, plus any node that leads to one of those
    /// without being reachable itself.
    static func stronglyConnectedComponents(
        roots: [Int], adjacency: NodeAdjacency
    ) throws -> [[Int]] {
        var isAssigned = [Bool](repeating: false, count: adjacency.outgoing.count)
        var components: [[Int]] = []
        for start in try finishOrder(roots: roots, outgoing: adjacency.outgoing).reversed()
        where !isAssigned[start] {
            isAssigned[start] = true
            var component: [Int] = []
            var stack = [start]
            while let node = stack.popLast() {
                component.append(node)
                for previous in adjacency.incoming[node] where !isAssigned[previous] {
                    isAssigned[previous] = true
                    stack.append(previous)
                }
            }
            components.append(component)
        }
        return components
    }

    /// The nodes in the order in which a depth-first search leaves them.
    ///
    /// The search keeps its own stack: a long chain of nodes would overflow the
    /// call stack.
    private static func finishOrder(roots: [Int], outgoing: [[Int]]) throws -> [Int] {
        var order: [Int] = []
        order.reserveCapacity(outgoing.count)
        var isVisited = [Bool](repeating: false, count: outgoing.count)
        var stack: [(node: Int, nextEdge: Int)] = []
        for root in roots where !isVisited[root] {
            try Task.checkCancellation()
            isVisited[root] = true
            stack.append((root, 0))
            while let (node, nextEdge) = stack.last {
                guard nextEdge < outgoing[node].count else {
                    order.append(node)
                    stack.removeLast()
                    continue
                }
                stack[stack.count - 1].nextEdge += 1
                let next = outgoing[node][nextEdge]
                if !isVisited[next] {
                    isVisited[next] = true
                    stack.append((next, 0))
                }
            }
        }
        return order
    }
}
