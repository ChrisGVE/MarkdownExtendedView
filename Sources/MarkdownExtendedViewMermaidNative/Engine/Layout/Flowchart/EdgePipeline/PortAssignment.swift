// PortAssignment.swift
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

/// Chooses where each edge touches its two nodes: first the sides, for one edge after
/// the other, then the position on each side, for all edges of that side together.
struct PortAssignment {
    let graph: Graph
    let nodes: SortedMap<String, NodeLayout>
    let config: LayoutConfig
    let ends: [EdgeEnds?]
    let roles: [FlowchartEdgeRole]
    /// Number of edge ends by node id.
    let nodeDegrees: [String: Int]
    let contentBounds: NodeBounds?
    private(set) var ports: [EdgePortInfo]
    /// The sides taken by the edges treated so far.
    private(set) var sideLoads = SideLoads()
    /// Straight lines between the chosen sides, to count crossings.
    private var sideChoiceSegments: [Routing.Segment] = []

    /// Where an edge touches its nodes until its sides are chosen.
    static let unassignedPort = EdgePortInfo(startSide: .right, endSide: .left, startOffset: 0, endOffset: 0)

    init(_ input: EdgePipeline.Input, ends: [EdgeEnds?]) throws {
        graph = input.graph
        nodes = input.nodes
        config = input.config
        self.ends = ends
        contentBounds = NodeBounds(visibleNodes: input.nodes)
        roles = try FlowchartRoles.classifyEdgeRoles(input.graph)
        var degrees: [String: Int] = [:]
        for edge in input.graph.edges {
            degrees[edge.from, default: 0] += 1
            degrees[edge.to, default: 0] += 1
        }
        nodeDegrees = degrees
        ports = Array(repeating: Self.unassignedPort, count: input.graph.edges.count)
    }

    /// The ports of every edge, by index into `Graph.edges`.
    static func assignPorts(_ input: EdgePipeline.Input, ends: [EdgeEnds?]) throws -> [EdgePortInfo] {
        var assignment = try PortAssignment(input, ends: ends)
        try assignment.chooseSides()
        try assignment.assignOffsets()
        return assignment.ports
    }

    // MARK: Sides

    /// Choose the sides of every edge.
    mutating func chooseSides() throws {
        for (index, edge) in graph.edges.enumerated() {
            try Task.checkCancellation()
            guard let ends = ends[index] else { continue }
            let sides = selectSides(index: index, edge: edge, ends: ends)
            sideLoads.bump(nodeId: edge.from, side: sides.start)
            sideLoads.bump(nodeId: edge.to, side: sides.end)
            ports[index].startSide = sides.start
            ports[index].endSide = sides.end
            sideChoiceSegments.append(Self.straightLine(between: ends, sides: sides))
        }
    }

    private func selectSides(index: Int, edge: Edge, ends: EdgeEnds) -> EdgeSideChoice {
        let (from, to) = (ends.from, ends.to)
        let role = roles[index]
        let allowLowDegreeBalancing = nodeDegrees[edge.from, default: 0] <= 4
            && nodeDegrees[edge.to, default: 0] <= 4
            && (edge.style == .dotted || role.isBackEdge || role.crossesSubgraphBoundary)
        let balanced = Routing.edgeSidesBalanced(
            fromId: edge.from, toId: edge.to, from: from, to: to,
            allowLowDegreeBalancing: allowLowDegreeBalancing, preferOuterSides: role.isBackEdge,
            direction: graph.direction, nodeDegrees: nodeDegrees, sideLoads: sideLoads
        )
        if role.isBackEdge {
            return Self.chooseOuterBackEdgeSides(
                ends, direction: graph.direction, bounds: contentBounds, fallback: balanced
            )
        }
        // Balancing must not add crossings.
        let primary = Routing.edgeSides(from: from, to: to, direction: graph.direction)
        guard !balanced.hasSameSides(as: primary) else { return balanced }
        return crossings(ends, sides: balanced) > crossings(ends, sides: primary) ? primary : balanced
    }

    /// How often the straight line between two sides crosses those of earlier edges.
    private func crossings(_ ends: EdgeEnds, sides: EdgeSideChoice) -> Int {
        let line = Self.straightLine(between: ends, sides: sides)
        return Routing.edgeCrossings(of: [line.start, line.end], withExisting: sideChoiceSegments).crossings
    }

    private static func straightLine(between ends: EdgeEnds, sides: EdgeSideChoice) -> Routing.Segment {
        Routing.Segment(
            start: Routing.anchorPoint(node: ends.from, side: sides.start, offset: 0),
            end: Routing.anchorPoint(node: ends.to, side: sides.end, offset: 0)
        )
    }

    /// The sides of an edge that runs against the direction of the diagram: the same
    /// one at both ends, on the side of the drawing that is nearer. When both are
    /// equally near, the half of the drawing decides in which the edge lies.
    static func chooseOuterBackEdgeSides(
        _ ends: EdgeEnds, direction: Direction, bounds: NodeBounds?, fallback: EdgeSideChoice
    ) -> EdgeSideChoice {
        guard let bounds else { return fallback }
        let (from, to) = (ends.from, ends.to)
        let side: EdgeSide
        if direction.isHorizontal {
            let isNearerToLow = isNearerToLowEnd(
                from: (from.y, from.height), to: (to.y, to.height), bounds: (bounds.minY, bounds.maxY)
            )
            side = isNearerToLow ? .top : .bottom
        } else {
            let isNearerToLow = isNearerToLowEnd(
                from: (from.x, from.width), to: (to.x, to.width), bounds: (bounds.minX, bounds.maxX)
            )
            side = isNearerToLow ? .left : .right
        }
        return EdgeSideChoice(start: side, end: side, isBackward: fallback.isBackward)
    }

    /// Whether two boxes lie nearer to the low end of the drawing than to its high
    /// end, along one axis.
    private static func isNearerToLowEnd(
        from: (start: Float, size: Float), to: (start: Float, size: Float), bounds: (low: Float, high: Float)
    ) -> Bool {
        let lowClearance = Float.minimum(from.start, to.start) - bounds.low
        let highClearance = bounds.high - Float.maximum(from.start + from.size, to.start + to.size)
        if abs(lowClearance - highClearance) <= 1 {
            let average = (from.start + from.size * 0.5 + to.start + to.size * 0.5) * 0.5
            return average <= (bounds.low + bounds.high) * 0.5
        }
        return lowClearance <= highClearance
    }

    // MARK: Positions

    /// Place the edge ends on each track.
    mutating func assignOffsets() throws {
        for group in try portCandidates() {
            try Task.checkCancellation()
            let labeledCount = group.candidates.filter { candidate in
                let role = roles[candidate.edgeIndex]
                return role.hasCenterLabel || role.hasEndpointLabel
            }.count
            let distribution = PortDistribution(
                track: group.track, node: group.node, candidates: group.candidates,
                labeledCount: labeledCount, config: config
            )
            for (candidate, offset) in zip(group.candidates, distribution.offsets()) {
                if candidate.isStart {
                    ports[candidate.edgeIndex].startOffset = offset
                } else {
                    ports[candidate.edgeIndex].endOffset = offset
                }
            }
        }
    }

    /// The edge ends that share a track of one node.
    private struct TrackGroup {
        struct Key: Hashable {
            var nodeId: String
            var track: PortTrack
        }

        /// The node itself, also when it stands for a subgraph and its edges end at the
        /// box of the subgraph.
        var node: NodeLayout
        var track: PortTrack
        var candidates: [PortCandidate] = []
    }

    /// The edge ends of every track, in the order of the edges.
    private func portCandidates() throws -> [TrackGroup] {
        let counts = sideCounts()
        var groups: [TrackGroup] = []
        var groupIndex: [TrackGroup.Key: Int] = [:]
        func add(_ candidate: PortCandidate, nodeId: String, side: EdgeSide) {
            guard let node = nodes[nodeId] else { return }
            let track = PortTrack.portTrack(
                node: node, side: side, degree: nodeDegrees[nodeId, default: 0],
                sideCount: counts.load(nodeId: nodeId, side: side),
                oppositeCount: counts.load(nodeId: nodeId, side: side.opposite)
            )
            let key = TrackGroup.Key(nodeId: nodeId, track: track)
            let index = groupIndex[key] ?? groups.count
            if index == groups.count {
                groupIndex[key] = index
                groups.append(TrackGroup(node: node, track: track))
            }
            groups[index].candidates.append(candidate)
        }

        for (index, edge) in graph.edges.enumerated() {
            try Task.checkCancellation()
            guard let ends = ends[index] else { continue }
            let port = ports[index]
            let start = Routing.anchorPoint(node: ends.from, side: port.startSide, offset: 0)
            let end = Routing.anchorPoint(node: ends.to, side: port.endSide, offset: 0)
            let startIdeal = Routing.idealPortPosition(remote: end, node: ends.from, side: port.startSide)
            let endIdeal = Routing.idealPortPosition(remote: start, node: ends.to, side: port.endSide)
            add(PortCandidate(edgeIndex: index, isStart: true, otherPosition: startIdeal),
                nodeId: edge.from, side: port.startSide)
            add(PortCandidate(edgeIndex: index, isStart: false, otherPosition: endIdeal),
                nodeId: edge.to, side: port.endSide)
        }
        return groups
    }

    /// The number of edge ends on each side of each node. Unlike in `sideLoads`, an
    /// edge with a missing node counts too, with the sides of `unassignedPort`.
    private func sideCounts() -> SideLoads {
        var counts = SideLoads()
        for (edge, port) in zip(graph.edges, ports) {
            counts.bump(nodeId: edge.from, side: port.startSide)
            counts.bump(nodeId: edge.to, side: port.endSide)
        }
        return counts
    }
}

/// The rectangle around a set of nodes.
struct NodeBounds: Equatable, Sendable {
    var minX: Float
    var maxX: Float
    var minY: Float
    var maxY: Float

    /// The rectangle around the nodes that are drawn, or `nil` when there are none.
    init?(visibleNodes nodes: SortedMap<String, NodeLayout>) {
        minX = .greatestFiniteMagnitude
        maxX = -.greatestFiniteMagnitude
        minY = .greatestFiniteMagnitude
        maxY = -.greatestFiniteMagnitude
        var isEmpty = true
        for (_, node) in nodes where !node.hidden && node.anchorSubgraph == nil {
            isEmpty = false
            minX = Float.minimum(minX, node.x)
            maxX = Float.maximum(maxX, node.x + node.width)
            minY = Float.minimum(minY, node.y)
            maxY = Float.maximum(maxY, node.y + node.height)
        }
        if isEmpty { return nil }
    }
}

private extension EdgeSide {
    var opposite: EdgeSide {
        switch self {
        case .left: return .right
        case .right: return .left
        case .top: return .bottom
        case .bottom: return .top
        }
    }
}
