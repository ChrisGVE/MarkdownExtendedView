// EdgeLaneAssignments.swift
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

/// How far each edge is moved sideways, so that edges do not run on one line.
struct EdgeLaneAssignments: Equatable, Sendable {
    /// Number of edges between each two nodes.
    var pairCounts: [EdgePairKey: Int]
    /// Position of each edge among those between the same two nodes, from 0.
    var pairIndex: [Int]
    /// Number of edges between the two nodes of each edge.
    var pairTotal: [Int]
    /// Offsets that part the long cross links of a flowchart.
    var crossEdgeOffsets: [Float]

    /// Plan the lanes of every edge.
    static func planEdgeLanes(
        graph: Graph, ends: [EdgeEnds?], config: LayoutConfig
    ) throws -> EdgeLaneAssignments {
        let pairCounts = Routing.buildEdgePairCounts(graph.edges)
        var seen: [EdgePairKey: Int] = [:]
        var pairIndex: [Int] = []
        var pairTotal: [Int] = []
        for edge in graph.edges {
            let key = EdgePairKey(edge)
            pairTotal.append(pairCounts[key] ?? 1)
            pairIndex.append(seen[key, default: 0])
            seen[key, default: 0] += 1
        }
        return EdgeLaneAssignments(
            pairCounts: pairCounts, pairIndex: pairIndex, pairTotal: pairTotal,
            crossEdgeOffsets: graph.kind == .flowchart
                ? try crossEdgeOffsets(graph: graph, ends: ends, config: config)
                : Array(repeating: 0, count: graph.edges.count)
        )
    }

    /// Offsets for the dotted and labelled edges that run mostly across the direction
    /// of the diagram. Those whose middles lie at about the same rank are spread
    /// around it.
    private static func crossEdgeOffsets(
        graph: Graph, ends: [EdgeEnds?], config: LayoutConfig
    ) throws -> [Float] {
        let isHorizontal = graph.direction.isHorizontal
        let bandSize = Float.maximum(config.nodeSpacing * 2, 30)
        var groups: [Int: [(edge: Int, sortKey: Float)]] = [:]
        for (index, edge) in graph.edges.enumerated() {
            try Task.checkCancellation()
            guard let ends = ends[index], edge.style == .dotted || edge.label != nil else { continue }
            let span = EdgeSpan(ends, direction: graph.direction)
            if span.cross <= span.main * 1.2 { continue }
            let from = EdgeEnds.center(of: ends.from)
            let to = EdgeEnds.center(of: ends.to)
            let middle = LayoutPoint(x: (from.x + to.x) * 0.5, y: (from.y + to.y) * 0.5)
            let band = (isHorizontal ? middle.x : middle.y) / bandSize
            let bucket = Routing.wholeNumber(band.rounded(.toNearestOrAwayFromZero))
            groups[bucket, default: []].append((index, isHorizontal ? middle.y : middle.x))
        }

        let spacing = Float.maximum(config.nodeSpacing * 0.45, 8)
        var offsets = [Float](repeating: 0, count: graph.edges.count)
        // The groups do not share edges, so their order does not matter.
        for group in groups.values where group.count > 1 {
            let sorted = group.sorted { a, b in
                if a.sortKey < b.sortKey { return true }
                if a.sortKey > b.sortKey { return false }
                return a.edge < b.edge
            }
            let center = (Float(sorted.count) - 1) * 0.5
            for (position, entry) in sorted.enumerated() {
                offsets[entry.edge] = (Float(position) - center) * spacing
            }
        }
        return offsets
    }

    /// The offset of each edge from the direct way between its ports.
    ///
    /// Edges between the same two nodes get a lane each. In a flowchart, an edge
    /// whose ports lie on different sides of the middle is moved towards the first.
    func effectiveOffsets(ports: [EdgePortInfo], kind: DiagramKind, config: LayoutConfig) -> [Float] {
        ports.enumerated().map { index, port in
            let offset = Self.laneOffset(index: pairIndex[index], count: pairTotal[index], config: config)
                + crossEdgeOffsets[index]
            return kind == .flowchart ? offset + Self.portBias(port, config: config) : offset
        }
    }

    /// Distance of lane `index` from the middle of `count` lanes.
    static func laneOffset(index: Int, count: Int, config: LayoutConfig) -> Float {
        guard count > 1 else { return 0 }
        return (Float(index) - (Float(count) - 1) / 2)
            * (config.nodeSpacing * LayoutConstants.multiEdgeOffsetRatio)
    }

    /// The part of a flowchart edge's offset that comes from its ports.
    static func portBias(_ port: EdgePortInfo, config: LayoutConfig) -> Float {
        let bias = (port.startOffset - port.endOffset) * LayoutConstants.flowchartPortRouteBiasRatio
        let limit = Float.maximum(config.nodeSpacing * LayoutConstants.flowchartPortRouteBiasMaxRatio, 8)
        return Routing.clamp(bias, from: -limit, to: limit)
    }
}

/// How far apart the centres of an edge's two boxes are, along the direction of the
/// diagram and across it.
struct EdgeSpan: Equatable, Sendable {
    var main: Float
    var cross: Float

    init(_ ends: EdgeEnds, direction: Direction) {
        let (dx, dy) = ends.centerDistance
        main = direction.isHorizontal ? abs(dx) : abs(dy)
        cross = direction.isHorizontal ? abs(dy) : abs(dx)
    }
}
