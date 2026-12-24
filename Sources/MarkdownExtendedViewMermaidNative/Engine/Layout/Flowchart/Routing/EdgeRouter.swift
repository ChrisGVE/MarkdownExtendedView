// EdgeRouter.swift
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
/// Finds the path of one edge: it collects candidates, measures them and keeps the
/// best.
///
/// Most candidates have two right-angled turns, at different places. The grid
/// search, which is much slower, only runs when none of them is clean.
struct EdgeRouter {
    let context: RouteContext
    let occupancy: EdgeOccupancy?
    /// The segments of the edges routed before this one.
    let existing: [Routing.Segment]
    /// Boxes of the obstacles that stand in the way of this edge.
    private let obstacles: [LayoutRect]
    /// Boxes of all labels but its own.
    private let labels: [LayoutRect]
    private(set) var candidates: [RouteCandidate] = []

    /// Closest distance to obstacles, labels and edges that costs nothing.
    private static let softNodeClearance: Float = 3
    private static let softLabelClearance: Float = 4
    private static let softEdgeClearance: Float = 4
    private static let ownLabelHardWeight = 6
    private static let ownLabelNearWeight = 3
    /// Length along other edges that makes a search for a detour worthwhile.
    private static let overlapDetourMin: Float = 3
    /// The search also starts when this part of a path, in cells, is in use, and at
    /// least this many cells.
    private static let overlapTriggerRatio: Float = 0.35
    private static let overlapTriggerMin: Float = 4

    init(context: RouteContext, occupancy: EdgeOccupancy?, existing: [Routing.Segment]) {
        self.context = context
        self.occupancy = occupancy
        self.existing = existing
        obstacles = context.obstacles.compactMap { obstacle in
            obstacle.blocksEdge(fromId: context.fromId, toId: context.toId) ? obstacle.rect : nil
        }
        labels = context.labelObstacles.compactMap { obstacle in
            obstacle.id == context.preferredLabelId ? nil : obstacle.rect
        }
    }

    /// Measure a path and add it to the candidates, unless it is unusable.
    mutating func addCandidate(_ points: [LayoutPoint]) {
        guard points.count >= 2, Routing.pathCoordinatesAreReasonable(points) else { return }
        let hits = Routing.intersections(of: points, with: obstacles) * 4
            + Routing.nearIntersections(of: points, with: obstacles, clearance: Self.softNodeClearance)
        let labelHits = Routing.intersections(of: points, with: labels) * 4
            + Routing.nearIntersections(of: points, with: labels, clearance: Self.softLabelClearance)
        var (crossings, overlap) = Routing.edgeCrossings(of: points, withExisting: existing)
        overlap += Routing.proximityPenalty(
            of: points, toExisting: existing, clearance: Self.softEdgeClearance
        )
        candidates.append(RouteCandidate(
            points: points,
            hits: hits,
            ownLabelScore: ownLabelScore(of: points),
            crossings: crossings,
            labelHits: labelHits,
            overlap: overlap,
            viaDistance: context.preferredLabelCenter.map {
                Routing.polylineDistance(points: points, to: $0)
            } ?? 0,
            bends: Routing.pathBendCount(points),
            length: Routing.pathLength(points)
        ))
    }

    private func ownLabelScore(of points: [LayoutPoint]) -> Int {
        guard let label = context.preferredLabelObstacle?.rect else { return 0 }
        let near = Routing.nearIntersections(
            of: points, with: [label], clearance: Float.maximum(context.preferredLabelClearance, 0)
        )
        return Routing.intersections(of: points, with: [label]) * Self.ownLabelHardWeight
            + near * Self.ownLabelNearWeight
    }

    /// The path of the best candidate, or `nil` without candidates.
    mutating func bestPath() -> [LayoutPoint]? {
        var best: RouteCandidate?
        for index in candidates.indices {
            candidates[index].occupancyScore = occupancy?.scorePath(candidates[index].points)
            let candidate = candidates[index]
            if let current = best,
               !candidate.isBetter(than: current, preferShorterTies: context.preferShorterTies) {
                continue
            }
            best = candidate
        }
        return best?.points
    }

    /// Whether every candidate so far has a flaw that a path further out may avoid.
    func needsDetour() throws -> Bool {
        guard !candidates.isEmpty else { return false }
        if candidates.allSatisfy({ $0.crossings > 0 })
            || candidates.allSatisfy({ $0.ownLabelScore > 0 })
            || candidates.allSatisfy({ $0.labelHits > 0 })
            || candidates.allSatisfy({ $0.overlap >= Self.overlapDetourMin }) {
            return true
        }
        guard hasUnobstructedCandidate, let occupancy, let freest = freestCandidate(in: occupancy) else {
            return false
        }
        let trigger = Float.maximum(
            (freest.length / occupancy.cell) * Self.overlapTriggerRatio, Self.overlapTriggerMin
        )
        return try occupancy.overlapCount(freest.points) >= Routing.wholeNumber(trigger.rounded(.up))
    }

    /// Whether some candidate stays clear of all obstacles. Without candidates there
    /// is nothing that a wider search could improve, which counts as clear.
    var hasUnobstructedCandidate: Bool {
        candidates.isEmpty || candidates.contains { $0.hits == 0 }
    }

    /// The candidate along the least used cells.
    private func freestCandidate(in occupancy: EdgeOccupancy) -> RouteCandidate? {
        var best: RouteCandidate?
        var bestScore = Int.max
        for candidate in candidates {
            let score = occupancy.scorePath(candidate.points)
            guard let current = best, score == bestScore else {
                if score < bestScore {
                    best = candidate
                    bestScore = score
                }
                continue
            }
            let isBetter: Bool
            if context.preferShorterTies {
                let tolerance = RouteCandidate.lengthTieTolerance
                isBetter = candidate.length + tolerance < current.length
                    || (abs(candidate.length - current.length) <= tolerance && candidate.bends < current.bends)
            } else {
                isBetter = candidate.bends < current.bends
                    || (candidate.bends == current.bends && candidate.length < current.length)
            }
            if isBetter { best = candidate }
        }
        return best
    }

    /// Whether a path found on the grid is good enough to spare the second search.
    static func isClean(_ candidate: RouteCandidate) -> Bool {
        candidate.hits == 0 && candidate.ownLabelScore == 0 && candidate.labelHits == 0
            && candidate.crossings == 0 && !(candidate.overlap >= overlapDetourMin)
    }
}
