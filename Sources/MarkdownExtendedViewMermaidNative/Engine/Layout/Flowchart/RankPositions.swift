// RankPositions.swift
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

/// Places nodes in rows, one for each rank, without lining them up.
enum RankPositions {

    /// Set the position of every node of `nodeIds`, from `origin` on.
    ///
    /// The nodes of a rank follow each other in the order of `nodeIds`. A node
    /// without a rank is in rank 0.
    static func assignPositions(
        nodeIds: [String], ranks: [String: Int], direction: Direction, config: LayoutConfig,
        nodes: inout SortedMap<String, NodeLayout>, origin: LayoutPoint
    ) {
        // An id listed twice is placed twice, both times in its last position.
        let order = Dictionary(
            nodeIds.enumerated().map { ($0.element, $0.offset) }, uniquingKeysWith: { $1 }
        )
        var rankNodes = [[String]](repeating: [], count: (ranks.values.max() ?? 0) + 1)
        for id in nodeIds { rankNodes[ranks[id] ?? 0].append(id) }

        var mainCursor: Float = 0
        for bucket in rankNodes {
            var crossCursor: Float = 0
            var depth: Float = 0
            for id in bucket.sorted(by: { order[$0] ?? .max < order[$1] ?? .max }) {
                guard var node = nodes[id] else { continue }
                if direction.isHorizontal {
                    node.x = origin.x + mainCursor
                    node.y = origin.y + crossCursor
                    crossCursor += node.height + config.nodeSpacing
                    depth = Float.maximum(depth, node.width)
                } else {
                    node.x = origin.x + crossCursor
                    node.y = origin.y + mainCursor
                    crossCursor += node.width + config.nodeSpacing
                    depth = Float.maximum(depth, node.height)
                }
                nodes[id] = node
            }
            mainCursor += depth + config.rankSpacing
        }
    }
}
