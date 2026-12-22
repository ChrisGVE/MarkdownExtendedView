// RouteLabels.swift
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

/// The place kept free for the label of an edge while the edges are routed.
struct RouteLabelPlan: Equatable, Sendable {
    /// Id of the reserved place in `RouteLabels.obstacles`.
    var obstacleId: String
    var obstacleIndex: Int
    /// Where along the path the label goes, from 0 to 1.
    var progress: Float
    var center: LayoutPoint
}

/// The labels in the middle of the edges, while the edges are routed.
///
/// A place is reserved for a label before any edge is routed. A flowchart keeps that
/// place and leads the path around it. In the other diagrams, the label moves to the
/// path once this is known.
struct RouteLabels {
    let kind: DiagramKind
    /// The measured labels, by index into `Graph.edges`.
    let labels: [TextBlock?]
    let padding: EdgeLabelPadding
    /// The labels of nodes and subgraphs, then the reserved places.
    var obstacles: [Obstacle]
    var plans: [RouteLabelPlan?]
    /// The centre found for each label; `nil` leaves the choice to the label placement.
    var anchors: [LayoutPoint?]

    /// - Parameters:
    ///   - ports: Where each edge touches its nodes.
    ///   - pairIndex: Position of each edge among those between the same two nodes.
    ///   - laneOffsets: How far each edge is moved sideways.
    ///   - obstacles: The labels of nodes and subgraphs.
    init(
        _ input: EdgePipeline.Input, ends: [EdgeEnds?], ports: [EdgePortInfo], pairIndex: [Int],
        laneOffsets: [Float], obstacles: [Obstacle]
    ) throws {
        let graph = input.graph
        self.init(
            kind: graph.kind, labels: input.labels, padding: EdgeLabelPadding.center(for: graph.kind),
            obstacles: obstacles, plans: Array(repeating: nil, count: graph.edges.count),
            anchors: Array(repeating: nil, count: graph.edges.count)
        )
        guard Self.shouldRouteLabelsVia(kind: graph.kind, nodes: input.nodes) else { return }

        for (index, port) in ports.enumerated() {
            try Task.checkCancellation()
            guard let label = labels.label(at: index), let ends = ends[index],
                  needsReservedPlace(label, config: input.config)
            else { continue }
            let center = ProvisionalLabelCenter(
                label: label, padding: padding, kind: graph.kind, direction: graph.direction,
                nodeSpacing: input.config.nodeSpacing,
                start: Routing.anchorPoint(node: ends.from, side: port.startSide, offset: port.startOffset),
                end: Routing.anchorPoint(node: ends.to, side: port.endSide, offset: port.endOffset),
                laneOffset: laneOffsets[index], prefersLowSide: pairIndex[index] % 2 == 0
            ).center
            reserve(index, label: label, center: center)
        }
    }

    init(
        kind: DiagramKind, labels: [TextBlock?], padding: EdgeLabelPadding, obstacles: [Obstacle],
        plans: [RouteLabelPlan?], anchors: [LayoutPoint?]
    ) {
        self.kind = kind
        self.labels = labels
        self.padding = padding
        self.obstacles = obstacles
        self.plans = plans
        self.anchors = anchors
    }

    /// Whether places are reserved at all. Entity-relationship diagrams place their
    /// labels later, as does a diagram with nodes that stand for labels.
    static func shouldRouteLabelsVia(kind: DiagramKind, nodes: SortedMap<String, NodeLayout>) -> Bool {
        kind != .er && !nodes.keys.contains { id in
            id.utf8.starts(with: "__elabel_".utf8) && id.utf8.suffix(2).elementsEqual("__".utf8)
        }
    }

    /// Whether a label takes room on its way. A short one in a flowchart does not: it
    /// finds its place later.
    private func needsReservedPlace(_ label: TextBlock, config: LayoutConfig) -> Bool {
        if label.width <= 0 || label.height <= 0 { return false }
        if kind != .flowchart || label.lines.count > 1 { return true }
        let characterCount = label.lines.reduce(0) { $0 + $1.unicodeScalars.count }
        return label.width >= config.nodeSpacing * 0.9 || characterCount >= 14
    }

    private mutating func reserve(_ index: Int, label: TextBlock, center: LayoutPoint) {
        let id = "edge-label-reserved:\(index)"
        plans[index] = RouteLabelPlan(
            obstacleId: id, obstacleIndex: obstacles.count, progress: 0.5, center: center
        )
        obstacles.append(Obstacle(id: id, rect: paddedBox(of: label, center: center)))
    }

    private func paddedBox(of label: TextBlock, center: LayoutPoint) -> LayoutRect {
        LayoutRect(
            x: center.x - label.width / 2 - padding.x,
            y: center.y - label.height / 2 - padding.y,
            width: label.width + 2 * padding.x,
            height: label.height + 2 * padding.y
        )
    }

    // MARK: After routing

    /// Bring the label of an edge and its path together: a flowchart leads the path
    /// around the reserved place, a class diagram leads it through the label's centre.
    /// An edge without a reserved place stays as it is.
    ///
    /// - Parameter updatesObstacle: Whether to move the reserved place as well, for the
    ///   edges still to come.
    mutating func sync(_ index: Int, points: inout [LayoutPoint], updatesObstacle: Bool) {
        guard plans.indices.contains(index), var plan = plans[index], points.count >= 2 else { return }
        if kind != .flowchart {
            plan.center = Routing.pathPoint(of: points, atProgress: plan.progress)
                ?? Routing.edgeLabelAnchor(of: points)
                ?? plan.center
            plans[index] = plan
        }
        anchors[index] = plan.center
        let box = labels.label(at: index).map { paddedBox(of: $0, center: plan.center) }

        switch kind {
        case .flowchart:
            let clearance = Float.maximum(Float.maximum(padding.y, padding.x) * 0.5, 8)
            if let box, let detour = Self.detourPath(points, around: box, clearance: clearance) {
                points = detour
            }
        case .state:
            break
        default:
            Routing.insertLabelViaPoint(plan.center, into: &points)
        }
        if updatesObstacle, let box, obstacles.indices.contains(plan.obstacleIndex) {
            obstacles[plan.obstacleIndex].rect = box
        }
    }

    /// The shortest path that leads around `box` along one of its four sides, or `nil`
    /// when `points` does not touch the box or no such path is free of it.
    static func detourPath(
        _ points: [LayoutPoint], around box: LayoutRect, clearance: Float
    ) -> [LayoutPoint]? {
        func touches(_ segment: Routing.Segment) -> Bool {
            Routing.segmentIntersectsRect(from: segment.start, to: segment.end, box)
        }
        let segments = Array(Routing.PathSegments(points))
        guard let first = segments.firstIndex(where: touches), let last = segments.lastIndex(where: touches)
        else { return nil }
        let entry = points[first]
        let exit = points[last + 1]

        /// The two levels, the one with the shorter way first.
        func nearerFirst(_ low: Float, _ high: Float, entry: Float, exit: Float) -> [Float] {
            let viaLow = abs(entry - low) + abs(exit - low)
            let viaHigh = abs(entry - high) + abs(exit - high)
            return viaLow <= viaHigh ? [low, high] : [high, low]
        }
        let columns = nearerFirst(
            box.x - clearance, box.x + box.width + clearance, entry: entry.x, exit: exit.x
        )
        let rows = nearerFirst(
            box.y - clearance, box.y + box.height + clearance, entry: entry.y, exit: exit.y
        )
        let ways = columns.map { [LayoutPoint(x: $0, y: entry.y), LayoutPoint(x: $0, y: exit.y)] }
            + rows.map { [LayoutPoint(x: entry.x, y: $0), LayoutPoint(x: exit.x, y: $0)] }

        var best: (path: [LayoutPoint], length: Float)?
        for way in ways {
            let path = Routing.compressPath(points[...first] + way + points[(last + 1)...])
            if Routing.PathSegments(path).contains(where: touches) { continue }
            let length = Routing.pathLength(path)
            if best.map({ length < $0.length }) ?? true { best = (path, length) }
        }
        return best?.path
    }
}
