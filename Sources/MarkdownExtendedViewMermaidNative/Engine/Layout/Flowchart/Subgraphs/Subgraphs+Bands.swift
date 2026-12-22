// Subgraphs+Bands.swift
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
/// The spacing of groups in the kinds other than flowcharts and state diagrams.
///
/// Group 0 is the nodes outside of all subgraphs. Each top-level subgraph is a group
/// of its own.
extension Subgraphs {

    /// Keep the groups of a diagram apart.
    ///
    /// Groups without an edge between them are packed into a small rectangle. Groups
    /// that edges join like a path start at the same place on the cross axis. Any
    /// others follow each other along the main axis.
    static func applySubgraphBands(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig
    ) throws {
        let topLevel = try SubgraphTree.topLevelSubgraphIndices(graph)
        let groupOf = groupNumbers(graph, topLevel: topLevel, nodes: nodes)
        var members = [[String]](repeating: [], count: topLevel.count + 1)
        for id in nodes.keys {
            if let group = groupOf[id] { members[group].append(id) }
        }

        let alongX = graph.direction.isHorizontal
        let bands = members.enumerated()
            .compactMap { number, ids in
                MemberBounds(of: ids, in: nodes).map {
                    Band(group: number, members: ids, bounds: $0)
                }
            }
            .sorted { left, right in
                if (left.group == 0) != (right.group == 0) { return left.group == 0 }
                return MemberBounds.isBefore(
                    (left.bounds.span(alongX: alongX).min, left.group),
                    (right.bounds.span(alongX: alongX).min, right.group)
                )
            }
        let spacing = config.rankSpacing * 0.8
        switch linkage(of: graph.edges, groupOf: groupOf, bandCount: bands.count) {
        case .path:
            alignBands(bands, alongX: !alongX, nodes: &nodes)
        case .none where bands.count > 1:
            try packBands(bands, alongX: alongX, spacing: spacing, nodes: &nodes)
        case .none, .other:
            stackBands(bands, alongX: alongX, spacing: spacing, nodes: &nodes)
        }
    }

    private struct Band {
        var group: Int
        var members: [String]
        var bounds: MemberBounds
    }

    /// The group of every node, by id.
    private static func groupNumbers(
        _ graph: Graph, topLevel: [Int], nodes: SortedMap<String, NodeLayout>
    ) -> [String: Int] {
        var groupOf: [String: Int] = [:]
        for (position, index) in topLevel.enumerated() {
            let subgraph = graph.subgraphs[index]
            for id in subgraph.nodes where nodes.contains(id) { groupOf[id] = position + 1 }
            if let anchorId = subgraphAnchorId(subgraph, nodes: nodes) {
                groupOf[anchorId] = position + 1
            }
        }
        for id in graph.nodes.keys where groupOf[id] == nil { groupOf[id] = 0 }
        return groupOf
    }

    // MARK: Edges between groups

    private enum Linkage {
        case none
        /// Fewer pairs of groups are linked than there are groups, and no group has more
        /// than two edges to others.
        case path
        case other
    }

    private static func linkage(
        of edges: [Edge], groupOf: [String: Int], bandCount: Int
    ) -> Linkage {
        var links: Set<[Int]> = []
        var degrees: [Int: Int] = [:]
        for edge in edges {
            guard let from = groupOf[edge.from], let to = groupOf[edge.to], from != to
            else { continue }
            links.insert([min(from, to), max(from, to)])
            // Parallel edges count each time.
            degrees[from, default: 0] += 1
            degrees[to, default: 0] += 1
        }
        guard let maxDegree = degrees.values.max() else { return .none }
        return links.count <= max(bandCount - 1, 0) && maxDegree <= 2 ? .path : .other
    }

    // MARK: Moving the groups

    /// Start every band where the first of them starts.
    private static func alignBands(
        _ bands: [Band], alongX: Bool, nodes: inout SortedMap<String, NodeLayout>
    ) {
        let starts = bands.map { $0.bounds.span(alongX: alongX).min }
        let target = starts.reduce(.greatestFiniteMagnitude, Float.minimum)
        for (band, start) in zip(bands, starts) {
            nodes.move(band.members, by: target - start, alongX: alongX)
        }
    }

    /// Put the bands one after the other, after the nodes outside of all subgraphs.
    private static func stackBands(
        _ bands: [Band], alongX: Bool, spacing: Float, nodes: inout SortedMap<String, NodeLayout>
    ) {
        let outside = bands.first { $0.group == 0 }
        var cursor = (outside?.bounds.span(alongX: alongX).max ?? 0) + spacing
        for band in bands where band.group != 0 {
            let start = band.bounds.span(alongX: alongX).min
            nodes.move(band.members, by: cursor - start, alongX: alongX)
            cursor += band.bounds.extent(alongX: alongX) + spacing
        }
    }

    /// Arrange the bands in lines along the main axis, using as little area as possible.
    private static func packBands(
        _ bands: [Band], alongX: Bool, spacing: Float, nodes: inout SortedMap<String, NodeLayout>
    ) throws {
        var bestArea = Float.greatestFiniteMagnitude
        var bestLines: [ArraySlice<Band>] = []
        for number in 1...bands.count {
            try Task.checkCancellation()
            // Horizontal diagrams try each length of a line, the others each number of
            // lines. The lines left over at the end then stay empty, and still count.
            let length = alongX ? number : (bands.count + number - 1) / number
            let lineCount = alongX ? (bands.count + number - 1) / number : number
            let lines = (0..<lineCount).map { line in
                bands[min(line * length, bands.count)..<min((line + 1) * length, bands.count)]
            }
            let area = packedArea(lines, alongX: alongX, spacing: spacing)
            if area < bestArea {
                bestArea = area
                bestLines = lines
            }
        }

        let origin = bands.reduce(
            into: (x: Float.greatestFiniteMagnitude, y: Float.greatestFiniteMagnitude)
        ) { origin, band in
            origin.x = Float.minimum(origin.x, band.bounds.minX)
            origin.y = Float.minimum(origin.y, band.bounds.minY)
        }
        var lineStart = alongX ? origin.y : origin.x
        for line in bestLines {
            var cursor = alongX ? origin.x : origin.y
            var depth: Float = 0
            for band in line {
                let main = band.bounds.span(alongX: alongX).min
                let cross = band.bounds.span(alongX: !alongX).min
                nodes.move(band.members, by: cursor - main, alongX: alongX)
                nodes.move(band.members, by: lineStart - cross, alongX: !alongX)
                cursor += band.bounds.extent(alongX: alongX) + spacing
                depth = Float.maximum(depth, band.bounds.extent(alongX: !alongX))
            }
            lineStart += depth + spacing
        }
    }

    /// The area of the rectangle around `lines`.
    private static func packedArea(
        _ lines: [ArraySlice<Band>], alongX: Bool, spacing: Float
    ) -> Float {
        var longest: Float = 0
        var total: Float = 0
        for line in lines {
            var length: Float = 0
            var depth: Float = 0
            for (position, band) in line.enumerated() {
                length += band.bounds.extent(alongX: alongX)
                if position + 1 < line.count { length += spacing }
                depth = Float.maximum(depth, band.bounds.extent(alongX: !alongX))
            }
            longest = Float.maximum(longest, length)
            total += depth
        }
        total += spacing * Float(lines.count - 1)
        return longest * total
    }
}
