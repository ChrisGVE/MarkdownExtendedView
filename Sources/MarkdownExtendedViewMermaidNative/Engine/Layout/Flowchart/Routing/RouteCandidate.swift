// RouteCandidate.swift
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
/// A possible path of an edge, with the measures by which paths are compared.
struct RouteCandidate {
    var points: [LayoutPoint]
    /// Obstacles hit, counted four times, plus obstacles passed too closely.
    var hits: Int
    /// Conflicts with the place reserved for the edge's own label, weighted.
    var ownLabelScore: Int
    /// Edges crossed.
    var crossings: Int
    /// Labels hit, counted four times, plus labels passed too closely.
    var labelHits: Int
    /// Length shared with other edges, plus a penalty for running close to them.
    var overlap: Float
    /// Distance from the point that the path should pass.
    var viaDistance: Float
    var bends: Int
    var length: Float
    /// Weight of the used cells along the path, when occupancy is tracked.
    var occupancyScore: Int?

    /// Two paths whose lengths differ by less than this count as equally long.
    static let lengthTieTolerance: Float = 2
    private static let viaTieTolerance: Float = 0.4

    /// Whether this path is preferred to `best`. The measures are compared in turn,
    /// and the first one that differs decides.
    func isBetter(than best: RouteCandidate, preferShorterTies: Bool) -> Bool {
        if hits != best.hits { return hits < best.hits }
        if ownLabelScore != best.ownLabelScore { return ownLabelScore < best.ownLabelScore }
        if crossings != best.crossings { return crossings < best.crossings }
        if labelHits != best.labelHits { return labelHits < best.labelHits }
        if abs(overlap - best.overlap) > 1e-4 { return overlap < best.overlap }
        if viaDistance + Self.viaTieTolerance < best.viaDistance { return true }
        if abs(viaDistance - best.viaDistance) > Self.viaTieTolerance { return false }
        if preferShorterTies {
            if length + Self.lengthTieTolerance < best.length { return true }
            if abs(length - best.length) > Self.lengthTieTolerance { return false }
            return usesFreerCells(than: best) ?? (bends < best.bends)
        }
        if bends != best.bends { return bends < best.bends }
        return usesFreerCells(than: best) ?? (length < best.length)
    }

    /// Whether the path has the lower occupancy score, or `nil` when the scores do
    /// not decide.
    private func usesFreerCells(than best: RouteCandidate) -> Bool? {
        guard let score = occupancyScore, let bestScore = best.occupancyScore, score != bestScore else {
            return nil
        }
        return score < bestScore
    }
}

/// The ends of a path: the points on the outlines of the two nodes, and the outer
/// ends of the straight stubs there, between which the router searches.
struct RouteEndpoints {
    var start: LayoutPoint
    var end: LayoutPoint
    var routeStart: LayoutPoint
    var routeEnd: LayoutPoint

    /// Beyond this number of obstacles, a stub is kept even if it runs into one.
    private static let maxObstaclesForStubCheck = 10

    init(context: RouteContext) {
        start = Routing.anchorPoint(node: context.from, side: context.startSide, offset: context.startOffset)
        end = Routing.anchorPoint(node: context.to, side: context.endSide, offset: context.endOffset)
        routeStart = Routing.portStubPoint(from: start, side: context.startSide, length: context.stubLength)
        routeEnd = Routing.portStubPoint(from: end, side: context.endSide, length: context.stubLength)
        guard context.obstacles.count <= Self.maxObstaclesForStubCheck else { return }

        // Drop a stub that would run into another node, whichever path follows it.
        let nodes = context.obstacles.filter {
            $0.members == nil && $0.id != context.fromId && $0.id != context.toId
        }
        if nodes.contains(where: { Routing.segmentIntersectsRect(from: start, to: routeStart, $0.rect) }) {
            routeStart = start
        }
        if nodes.contains(where: { Routing.segmentIntersectsRect(from: routeEnd, to: end, $0.rect) }) {
            routeEnd = end
        }
    }

    /// The path between the stubs that runs up or down at `x`.
    func path(crossingAtX x: Float) -> [LayoutPoint] {
        [routeStart, LayoutPoint(x: x, y: routeStart.y), LayoutPoint(x: x, y: routeEnd.y), routeEnd]
    }

    /// The path between the stubs that runs left or right at `y`.
    func path(crossingAtY y: Float) -> [LayoutPoint] {
        [routeStart, LayoutPoint(x: routeStart.x, y: y), LayoutPoint(x: routeEnd.x, y: y), routeEnd]
    }
}
