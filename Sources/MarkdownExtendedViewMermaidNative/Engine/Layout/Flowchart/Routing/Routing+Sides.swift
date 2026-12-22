// Routing+Sides.swift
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
/// Choice of the sides at which an edge leaves its source and enters its target.
extension Routing {
    /// How much wider than high (or the reverse) the way must be to decide the axis.
    private static let directionPrefRatio: Float = 1.35
    /// How much longer than the preferred way another pair of sides may be.
    private static let routeDetourThreshold: Float = 120
    /// Edge ends on one side beyond which another side becomes attractive.
    private static let sideLoadSoftCap: Float = 6
    /// A hub keeps to the main axis unless the cross distance exceeds the main one
    /// by this ratio, and its sides carry this many ends.
    private static let hubDiversifyGeomRatio: Float = 1.35
    private static let hubDiversifyLoadSum = 14
    /// Ends on the preferred sides from which nodes of few edges are balanced too.
    private static let lowDegreeBalanceMinPrimaryLoad = 4

    /// The sides facing each other, judged from the positions of the nodes and, when
    /// these do not decide, from the direction of the diagram.
    static func edgeSides(from: NodeLayout, to: NodeLayout, direction: Direction) -> EdgeSideChoice {
        let dx = (to.x + to.width / 2) - (from.x + from.width / 2)
        let dy = (to.y + to.height / 2) - (from.y + from.height / 2)
        let xOverlap = spansOverlap(from.x, from.width, to.x, to.width)
        let yOverlap = spansOverlap(from.y, from.height, to.y, to.height)

        let ratio = abs(dx) / Float.maximum(abs(dy), 1e-3)
        let prefersHorizontal = ratio > directionPrefRatio || (yOverlap && ratio > 0.9)
        let prefersVertical = ratio < (1 / directionPrefRatio) || (xOverlap && ratio < 1.1)
        let useHorizontal = prefersHorizontal == prefersVertical ? isHorizontal(direction) : prefersHorizontal
        return useHorizontal
            ? horizontalSides(from: from, to: to, dx: dx)
            : verticalSides(from: from, to: to, dy: dy)
    }

    /// Choose sides that also spread the edges of busy nodes.
    ///
    /// - Parameters:
    ///   - allowLowDegreeBalancing: Balance nodes of fewer than six edges as well.
    ///   - preferOuterSides: Use the same outer side for both ends, so that the edge
    ///     runs around the drawing.
    ///   - nodeDegrees: Number of edge ends by node id.
    ///   - sideLoads: The sides taken by the edges treated before this one.
    static func edgeSidesBalanced(
        fromId: String, toId: String, from: NodeLayout, to: NodeLayout,
        allowLowDegreeBalancing: Bool, preferOuterSides: Bool, direction: Direction,
        nodeDegrees: [String: Int], sideLoads: SideLoads
    ) -> EdgeSideChoice {
        let primary = edgeSides(from: from, to: to, direction: direction)
        if preferOuterSides {
            let side = outerSide(from: from, to: to, direction: direction)
            return EdgeSideChoice(start: side, end: side, isBackward: primary.isBackward)
        }
        func load(_ choice: EdgeSideChoice) -> Int {
            sideLoads.load(nodeId: fromId, side: choice.start) + sideLoads.load(nodeId: toId, side: choice.end)
        }
        let fromDegree = nodeDegrees[fromId] ?? 0
        let toDegree = nodeDegrees[toId] ?? 0
        if fromDegree < 6 && toDegree < 6 {
            guard allowLowDegreeBalancing, load(primary) >= lowDegreeBalanceMinPrimaryLoad else { return primary }
        }

        let dx = (to.x + to.width / 2) - (from.x + from.width / 2)
        let dy = (to.y + to.height / 2) - (from.y + from.height / 2)
        // Spreading the many edges of a hub to its leaves over all sides makes them
        // cross, so these keep to the main axis of the diagram.
        if (fromDegree >= 10 && toDegree <= 4) || (toDegree >= 10 && fromDegree <= 4) {
            let runsAlongX = isHorizontal(direction)
            let forced = runsAlongX
                ? horizontalSides(from: from, to: to, dx: dx)
                : verticalSides(from: from, to: to, dy: dy)
            let mainAxis = runsAlongX ? abs(dx) : abs(dy)
            let crossAxis = runsAlongX ? abs(dy) : abs(dx)
            let canDiversify = load(forced) >= hubDiversifyLoadSum
                && crossAxis > mainAxis * hubDiversifyGeomRatio
            if !canDiversify { return forced }
        }

        let options = sideOptions(primary: primary, from: from, to: to, dx: dx, dy: dy)
        return leastLoaded(options, primary: primary, from: from, to: to) { choice in
            (Float(sideLoads.load(nodeId: fromId, side: choice.start)),
             Float(sideLoads.load(nodeId: toId, side: choice.end)))
        }
    }

    private static func spansOverlap(_ a: Float, _ aSize: Float, _ b: Float, _ bSize: Float) -> Bool {
        abs(Float.maximum(a, b) - Float.minimum(a + aSize, b + bSize)) < 1e-3
            || (a < b + bSize && b < a + aSize)
    }

    private static func horizontalSides(from: NodeLayout, to: NodeLayout, dx: Float) -> EdgeSideChoice {
        let isBackward = to.x + to.width < from.x
        return dx >= 0
            ? EdgeSideChoice(start: .right, end: .left, isBackward: isBackward)
            : EdgeSideChoice(start: .left, end: .right, isBackward: isBackward)
    }

    private static func verticalSides(from: NodeLayout, to: NodeLayout, dy: Float) -> EdgeSideChoice {
        let isBackward = to.y + to.height < from.y
        return dy >= 0
            ? EdgeSideChoice(start: .bottom, end: .top, isBackward: isBackward)
            : EdgeSideChoice(start: .top, end: .bottom, isBackward: isBackward)
    }

    private static func outerSide(from: NodeLayout, to: NodeLayout, direction: Direction) -> EdgeSide {
        if isHorizontal(direction) {
            return (to.y + to.height / 2) >= (from.y + from.height / 2) ? .bottom : .top
        }
        return (to.x + to.width / 2) >= (from.x + from.width / 2) ? .right : .left
    }

    /// `primary`, then the horizontal and the vertical pair of sides if they differ
    /// from it.
    private static func sideOptions(
        primary: EdgeSideChoice, from: NodeLayout, to: NodeLayout, dx: Float, dy: Float
    ) -> [EdgeSideChoice] {
        // Unlike in `horizontalSides` and `verticalSides`, a target wholly to the left
        // or above does not count as backward here.
        let horizontal = dx >= 0
            ? EdgeSideChoice(start: .right, end: .left, isBackward: to.x + to.width < from.x)
            : EdgeSideChoice(start: .left, end: .right, isBackward: to.x > from.x + from.width)
        let vertical = dy >= 0
            ? EdgeSideChoice(start: .bottom, end: .top, isBackward: to.y + to.height < from.y)
            : EdgeSideChoice(start: .top, end: .bottom, isBackward: to.y > from.y + from.height)
        return [primary] + [horizontal, vertical].filter { !$0.hasSameSides(as: primary) }
    }

    /// The option with the best score: few edge ends on its sides first, then a
    /// short way.
    private static func leastLoaded(
        _ options: [EdgeSideChoice], primary: EdgeSideChoice, from: NodeLayout, to: NodeLayout,
        loads: (EdgeSideChoice) -> (from: Float, to: Float)
    ) -> EdgeSideChoice {
        func manhattan(_ choice: EdgeSideChoice) -> Float {
            let start = anchorPoint(node: from, side: choice.start, offset: 0)
            let end = anchorPoint(node: to, side: choice.end, offset: 0)
            return abs(end.x - start.x) + abs(end.y - start.y)
        }
        let longest = manhattan(primary) * directionPrefRatio + routeDetourThreshold
        var best = primary
        var bestScore = Float.greatestFiniteMagnitude
        var bestTiebreak = Float.greatestFiniteMagnitude
        for option in options {
            let load = loads(option)
            let isPrimary = option.hasSameSides(as: primary)
            let distance = manhattan(option)
            if !isPrimary && distance > longest { continue }

            let loadScore = load.from * load.from + load.to * load.to + (load.from + load.to) * 0.5
            let overload = Float.maximum(load.from - sideLoadSoftCap, 0)
                + Float.maximum(load.to - sideLoadSoftCap, 0)
            let axisPenalty: Float = option.start.isVertical == primary.start.isVertical ? 0 : 5
            let score = loadScore * 9
                + overload * overload * 6
                + distance * 0.22
                + axisPenalty
                + (isPrimary ? 0 : 2)
                + (option.isBackward && !primary.isBackward ? 4 : 0)
            let tiebreak = distance + load.from + load.to
            if score < bestScore || (abs(score - bestScore) < 1e-4 && tiebreak < bestTiebreak) {
                best = option
                bestScore = score
                bestTiebreak = tiebreak
            }
        }
        return best
    }
}
