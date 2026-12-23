// PathCleanup+Simplify.swift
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
extension PathCleanup {
    /// Coordinates that differ by no more than this lie on one line.
    private static let alignmentTolerance: Float = 1e-3
    /// A path that strays less than this from a straight line is drawn as one.
    private static let straightTolerance: Float = 1
    /// How far from the outline of a node a path may end.
    private static let outlineTolerance: Float = 3

    // MARK: Runs and jitter

    /// Remove movements to and fro on one line, and draw almost straight paths
    /// straight.
    static func simplifyFlowchartAxisOscillations(_ routedPoints: inout [[LayoutPoint]]) {
        for index in routedPoints.indices {
            let collapsed = collapseAxisAlignedRuns(routedPoints[index])
            routedPoints[index] = collapseNearAxisAlignedPath(collapsed) ?? collapsed
        }
    }

    /// A single horizontal or vertical segment in place of a path that hardly leaves
    /// it, or `nil` for any other path.
    static func collapseNearAxisAlignedPath(_ points: [LayoutPoint]) -> [LayoutPoint]? {
        guard points.count >= 3, let first = points.first, let last = points.last else { return nil }
        let minX = points.reduce(Float.greatestFiniteMagnitude) { Float.minimum($0, $1.x) }
        let maxX = points.reduce(-Float.greatestFiniteMagnitude) { Float.maximum($0, $1.x) }
        let minY = points.reduce(Float.greatestFiniteMagnitude) { Float.minimum($0, $1.y) }
        let maxY = points.reduce(-Float.greatestFiniteMagnitude) { Float.maximum($0, $1.y) }
        // The span bounds every single step as well.
        if maxX - minX <= straightTolerance && maxY - minY > straightTolerance {
            let x = (minX + maxX) * 0.5
            return [LayoutPoint(x: x, y: first.y), LayoutPoint(x: x, y: last.y)]
        }
        if maxY - minY <= straightTolerance && maxX - minX > straightTolerance {
            let y = (minY + maxY) * 0.5
            return [LayoutPoint(x: first.x, y: y), LayoutPoint(x: last.x, y: y)]
        }
        return nil
    }

    /// Replace every run of points on one horizontal or vertical line by its ends,
    /// even where the path goes back and forth on it.
    static func collapseAxisAlignedRuns(_ points: [LayoutPoint]) -> [LayoutPoint] {
        guard points.count > 2 else { return points }
        var collapsed = [points[0]]
        var tail = points[0]
        var index = 0
        while index + 1 < points.count {
            let current = points[index]
            var end = index + 1
            if isAligned(points[end].x, current.x) {
                while end + 1 < points.count, isAligned(points[end + 1].x, current.x) { end += 1 }
            } else if isAligned(points[end].y, current.y) {
                while end + 1 < points.count, isAligned(points[end + 1].y, current.y) { end += 1 }
            }
            if !isAligned(points[end].x, tail.x) || !isAligned(points[end].y, tail.y) {
                tail = points[end]
                collapsed.append(tail)
            }
            index = end
        }
        return Routing.compressPath(collapsed)
    }

    private static func isAligned(_ a: Float, _ b: Float) -> Bool {
        abs(a - b) <= alignmentTolerance
    }

    // MARK: Detours

    /// Replace paths of four or more bends by simpler ones, where that costs neither
    /// crossings nor overlaps.
    static func simplifyFlowchartDetourRectangles(
        graph: Graph, nodes: SortedMap<String, NodeLayout>, routedPoints: inout [[LayoutPoint]]
    ) throws {
        guard graph.edges.count >= 2 else { return }
        let boxes = NodeBoxes(nodes)
        var others = SegmentIndex()
        var ranges: [Range<Int>] = []
        for path in routedPoints {
            let start = others.endIndex
            others.append(path)
            ranges.append(start..<others.endIndex)
        }
        for (index, edge) in zip(routedPoints.indices, graph.edges) {
            try Task.checkCancellation()
            let points = routedPoints[index]
            guard Routing.pathBendCount(points) >= 4, let from = nodes[edge.from], let to = nodes[edge.to]
            else { continue }
            let candidates = detourRectangleCandidates(points)
                + shoulderCandidates(points)
                + spineCandidates(points, from: from, to: to)
            others.remove(ranges[index])
            let simplified = simplestPath(
                candidates, insteadOf: points, among: others,
                obstacles: boxes.others(fromId: edge.from, toId: edge.to)
            )
            if let simplified { routedPoints[index] = simplified }
            // A simpler path has fewer segments, so it needs no more than the old numbers.
            others.insert(routedPoints[index], at: ranges[index].lowerBound)
        }
    }

    /// The candidate with the fewest bends that crosses and overlaps `others` no more
    /// than `points` does, or `nil` when none is simpler.
    private static func simplestPath(
        _ candidates: [[LayoutPoint]], insteadOf points: [LayoutPoint], among others: SegmentIndex,
        obstacles: Obstacles
    ) -> [LayoutPoint]? {
        let meter = ConflictMeter(for: points, among: others)
        guard var best = meter.measure(points, among: others) else { return nil }
        var bestBends = Routing.pathBendCount(points)
        for candidate in candidates where candidate.count < points.count {
            let bends = Routing.pathBendCount(candidate)
            guard bends < bestBends, !obstacles.areHit(by: candidate),
                  let measured = meter.measure(candidate, among: others, maxCrossings: best.crossings)
            else { continue }
            if measured.crossings < best.crossings
                || (measured.crossings == best.crossings && measured.overlap <= best.overlap + 0.05) {
                best = measured
                bestBends = bends
            }
        }
        return best.points == points ? nil : best.points
    }

    /// Whether each segment of `points` is vertical.
    private static func verticalPattern(_ points: [LayoutPoint]) -> [Bool] {
        Routing.PathSegments(points).map { isAligned($0.start.x, $0.end.x) }
    }

    /// Two-turn paths in place of one that goes around a rectangle.
    static func detourRectangleCandidates(_ points: [LayoutPoint]) -> [[LayoutPoint]] {
        guard points.count == 6,
              Routing.PathSegments(points).allSatisfy({
                isAligned($0.start.x, $0.end.x) || isAligned($0.start.y, $0.end.y)
              })
        else { return [] }
        switch verticalPattern(points) {
        case [true, false, true, false, true]:
            return [points[1].y, points[3].y].map { path(from: points[0], to: points[5], crossingAtY: $0) }
        case [false, true, false, true, false]:
            return [points[1].x, points[3].x].map { path(from: points[0], to: points[5], crossingAtX: $0) }
        default:
            return []
        }
    }

    /// Three-turn paths in place of one with a step near one of its ends.
    static func shoulderCandidates(_ points: [LayoutPoint]) -> [[LayoutPoint]] {
        guard points.count == 6 else { return [] }
        let candidates: [[LayoutPoint]]
        switch verticalPattern(points) {
        case [true, false, true, false, true]:
            candidates = [
                points[0...2] + [LayoutPoint(x: points[2].x, y: points[5].y), points[5]],
                [points[0], LayoutPoint(x: points[0].x, y: points[3].y)] + points[3...5],
            ]
        case [false, true, false, true, false]:
            candidates = [
                points[0...2] + [LayoutPoint(x: points[5].x, y: points[2].y), points[5]],
                [points[0], LayoutPoint(x: points[3].x, y: points[0].y)] + points[3...5],
            ]
        default:
            return []
        }
        return candidates.map(Routing.compressPath)
    }

    /// Two-turn paths that cross at each level the path already uses.
    static func spineCandidates(
        _ points: [LayoutPoint], from: NodeLayout, to: NodeLayout
    ) -> [[LayoutPoint]] {
        guard points.count >= 4, let first = points.first, let last = points.last else { return [] }
        let dx = (to.x + to.width * 0.5) - (from.x + from.width * 0.5)
        let dy = (to.y + to.height * 0.5) - (from.y + from.height * 0.5)
        let isMostlyVertical = abs(dy) >= abs(dx)
        let start = EndDirections(at: first, of: from, isMostlyVertical: isMostlyVertical)
        let end = EndDirections(at: last, of: to, isMostlyVertical: isMostlyVertical)
        let inner = points.dropFirst().dropLast()
        if start.vertical && end.vertical {
            return distinctLevels(inner.map(\.y)).map { path(from: first, to: last, crossingAtY: $0) }
        }
        if start.horizontal && end.horizontal {
            return distinctLevels(inner.map(\.x)).map { path(from: first, to: last, crossingAtX: $0) }
        }
        return []
    }

    /// The directions in which a path may leave a node where it touches it.
    private struct EndDirections {
        let vertical: Bool
        let horizontal: Bool

        init(at point: LayoutPoint, of node: NodeLayout, isMostlyVertical: Bool) {
            let tolerance = PathCleanup.outlineTolerance
            let right = node.x + node.width
            let bottom = node.y + node.height
            let isWithinWidth = point.x >= node.x - tolerance && point.x <= right + tolerance
            let isWithinHeight = point.y >= node.y - tolerance && point.y <= bottom + tolerance
            let isOnTopOrBottom = isWithinWidth
                && (abs(point.y - node.y) <= tolerance || abs(point.y - bottom) <= tolerance)
            let isOnLeftOrRight = isWithinHeight
                && (abs(point.x - node.x) <= tolerance || abs(point.x - right) <= tolerance)
            vertical = isOnTopOrBottom || (!isOnLeftOrRight && isMostlyVertical)
            horizontal = isOnLeftOrRight || (!isOnTopOrBottom && !isMostlyVertical)
        }
    }

    /// The values in increasing order, without those that hardly differ from the one
    /// before.
    private static func distinctLevels(_ values: [Float]) -> [Float] {
        values.sorted().reduce(into: []) { levels, value in
            if let last = levels.last, isAligned(value, last) { return }
            levels.append(value)
        }
    }

    private static func path(from start: LayoutPoint, to end: LayoutPoint, crossingAtY y: Float) -> [LayoutPoint] {
        Routing.compressPath([start, LayoutPoint(x: start.x, y: y), LayoutPoint(x: end.x, y: y), end])
    }

    private static func path(from start: LayoutPoint, to end: LayoutPoint, crossingAtX x: Float) -> [LayoutPoint] {
        Routing.compressPath([start, LayoutPoint(x: x, y: start.y), LayoutPoint(x: x, y: end.y), end])
    }
}
