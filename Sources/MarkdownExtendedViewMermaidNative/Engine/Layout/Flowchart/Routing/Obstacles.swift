// Obstacles.swift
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
/// A rectangle that edges should keep out of: a node, a subgraph or a label.
struct Obstacle: Equatable, Sendable {
    /// The node id for a node; a prefixed name for the others.
    var id: String
    var rect: LayoutRect
    /// Ids of the nodes inside, for a subgraph. Their edges may enter it.
    var members: Set<String>?

    /// Whether the obstacle stands in the way of an edge between the two nodes: it
    /// is neither one of them nor a subgraph that holds one of them.
    func blocksEdge(fromId: String, toId: String) -> Bool {
        if id == fromId || id == toId { return false }
        guard let members else { return true }
        return !members.contains(fromId) && !members.contains(toId)
    }
}

extension Routing {
    /// Space kept around nodes and subgraphs, as a part of the node spacing.
    private static let obstaclePadRatio: Float = 0.35
    private static let obstaclePadMin: Float = 6
    /// Space kept around the labels of nodes and of subgraphs.
    private static let labelObstacleNodePad: Float = 2
    private static let labelObstacleSubgraphPad: Float = 3

    /// The obstacles made by the nodes and subgraphs of a diagram.
    ///
    /// Hidden nodes, nodes standing for a subgraph, and subgraphs without label and
    /// border are left out.
    static func buildObstacles(
        nodes: SortedMap<String, NodeLayout>, subgraphs: [SubgraphLayout], config: LayoutConfig
    ) -> [Obstacle] {
        let pad = Float.maximum(config.nodeSpacing * obstaclePadRatio, obstaclePadMin)
        var obstacles: [Obstacle] = []
        var anchorIds: [Int: [String]] = [:]
        for (_, node) in nodes {
            if let subgraph = node.anchorSubgraph {
                anchorIds[subgraph, default: []].append(node.id)
            } else if !node.hidden {
                obstacles.append(Obstacle(id: node.id, rect: expanded(box(of: node), by: pad)))
            }
        }
        for (index, subgraph) in subgraphs.enumerated() {
            if isBlank(subgraph.label) && subgraph.style.stroke == "none" && subgraph.style.fill == "none" {
                continue
            }
            let rect = LayoutRect(x: subgraph.x, y: subgraph.y, width: subgraph.width, height: subgraph.height)
            obstacles.append(Obstacle(
                id: "subgraph:\(subgraph.label)",
                rect: expanded(rect, by: pad),
                members: Set(subgraph.nodes).union(anchorIds[index] ?? [])
            ))
        }
        return obstacles
    }

    /// The obstacles made by the labels of the nodes and subgraphs of a diagram.
    static func buildLabelObstacles(
        nodes: SortedMap<String, NodeLayout>, subgraphs: [SubgraphLayout]
    ) -> [Obstacle] {
        var obstacles: [Obstacle] = []
        let nodePad = labelObstacleNodePad
        for (_, node) in nodes where !node.hidden && node.anchorSubgraph == nil {
            let label = node.label
            if label.width <= 0 || label.height <= 0 || label.lines.allSatisfy(isBlank) { continue }
            obstacles.append(Obstacle(id: "node-label:\(node.id)", rect: LayoutRect(
                x: node.x + (node.width - label.width) / 2 - nodePad,
                y: node.y + (node.height - label.height) / 2 - nodePad,
                width: label.width + nodePad * 2,
                height: label.height + nodePad * 2
            )))
        }
        let subgraphPad = labelObstacleSubgraphPad
        for subgraph in subgraphs {
            let label = subgraph.labelBlock
            if isBlank(subgraph.label) || label.width <= 0 || label.height <= 0 { continue }
            // Close to where a flowchart draws the title.
            obstacles.append(Obstacle(id: "subgraph-label:\(subgraph.label)", rect: LayoutRect(
                x: subgraph.x + 12 - subgraphPad,
                y: subgraph.y + 6 - subgraphPad,
                width: label.width + subgraphPad * 2,
                height: label.height + subgraphPad * 2
            )))
        }
        return obstacles
    }

    /// The rectangle around `node`.
    static func box(of node: NodeLayout) -> LayoutRect {
        LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height)
    }

    private static func isBlank(_ text: String) -> Bool {
        text.unicodeScalars.allSatisfy(\.properties.isWhitespace)
    }

    /// How often `points` runs into an obstacle that stands in the way of the edge.
    /// Every pair of a segment and an obstacle counts once.
    static func pathObstacleIntersections(
        of points: [LayoutPoint], obstacles: [Obstacle], fromId: String, toId: String
    ) -> Int {
        intersections(of: points, with: obstacles.compactMap { obstacle in
            obstacle.blocksEdge(fromId: fromId, toId: toId) ? obstacle.rect : nil
        })
    }

    /// How often `points` runs into a label other than `ignoredLabelId`.
    static func pathLabelIntersections(
        of points: [LayoutPoint], labelObstacles: [Obstacle], ignoring ignoredLabelId: String?
    ) -> Int {
        intersections(of: points, with: labelObstacles.compactMap { obstacle in
            obstacle.id == ignoredLabelId ? nil : obstacle.rect
        })
    }

    /// Number of pairs of a segment and a rectangle that touch.
    static func intersections(of points: [LayoutPoint], with rects: [LayoutRect]) -> Int {
        var count = 0
        for segment in PathSegments(points) {
            for rect in rects where segmentIntersectsRect(from: segment.start, to: segment.end, rect) {
                count += 1
            }
        }
        return count
    }

    /// Number of pairs of a segment and a rectangle that do not touch but come closer
    /// than `clearance`.
    static func nearIntersections(
        of points: [LayoutPoint], with rects: [LayoutRect], clearance: Float
    ) -> Int {
        guard clearance > 0 else { return 0 }
        var count = 0
        for segment in PathSegments(points) {
            for rect in rects
            where !segmentIntersectsRect(from: segment.start, to: segment.end, rect)
                && segmentIntersectsRect(from: segment.start, to: segment.end, expanded(rect, by: clearance)) {
                count += 1
            }
        }
        return count
    }
}

/// The two nodes of an edge, whichever is the source.
struct EdgePairKey: Hashable, Sendable {
    let first: String
    let second: String

    init(_ edge: Edge) {
        if String.isOrderedBefore(edge.to, edge.from) {
            first = edge.to
            second = edge.from
        } else {
            first = edge.from
            second = edge.to
        }
    }
}

extension Routing {
    /// Number of edges between each two nodes.
    static func buildEdgePairCounts(_ edges: [Edge]) -> [EdgePairKey: Int] {
        var counts: [EdgePairKey: Int] = [:]
        for edge in edges {
            counts[EdgePairKey(edge), default: 0] += 1
        }
        return counts
    }
}
