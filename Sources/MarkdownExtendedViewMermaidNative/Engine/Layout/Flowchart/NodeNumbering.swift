// NodeNumbering.swift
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

/// Numbers standing for the node ids of one layout step, counted from 0.
///
/// Ranking visits every node and edge many times. It works on these numbers, so
/// that the ids are hashed and compared only when they are numbered.
struct NodeNumbering {
    /// The ids, by number.
    private(set) var ids: [String] = []
    private var numbers: [String: Int] = [:]

    /// Number `ids` in the order given, once each.
    init(_ ids: some Sequence<String>) {
        for id in ids { number(for: id) }
    }

    var count: Int { ids.count }

    /// The number of `id`, if it has one.
    subscript(id: String) -> Int? { numbers[id] }

    /// The number of `id`, which gets the next free one if it is new.
    @discardableResult
    mutating func number(for id: String) -> Int {
        if let number = numbers[id] { return number }
        let number = ids.count
        numbers[id] = number
        ids.append(id)
        return number
    }

    /// The numbers of the two ends of `edge`, if both have one.
    func numberedEdge(for edge: Edge) -> NumberedEdge? {
        guard let from = numbers[edge.from], let to = numbers[edge.to] else { return nil }
        return NumberedEdge(from: from, to: to)
    }
}

/// An edge between numbered nodes.
struct NumberedEdge: Equatable {
    var from: Int
    var to: Int
}

/// The neighbours of every numbered node, each list in the order of the edges.
///
/// A node reached by several edges is listed once for each.
struct NodeAdjacency {
    private(set) var outgoing: [[Int]]
    private(set) var incoming: [[Int]]

    init(nodeCount: Int, links: some Sequence<NumberedEdge>) {
        outgoing = Array(repeating: [], count: nodeCount)
        incoming = outgoing
        for link in links {
            outgoing[link.from].append(link.to)
            incoming[link.to].append(link.from)
        }
    }
}
