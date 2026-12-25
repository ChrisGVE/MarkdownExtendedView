// SequenceLabelSearch+Cost.swift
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

extension SequenceLabelSearch {

    /// The centre of the candidate that costs least, the first one of several.
    func cheapest(
        _ candidates: [Candidate], for label: TextBlock, _ place: SequenceLabelPlace,
        anchor: LayoutPoint, at index: Int
    ) -> LayoutPoint {
        let areas = candidates.map { place.area(of: label, at: $0.center) }
        // Only what is near one of the candidates can add to the cost of any.
        let surroundings = Self.surroundings(of: areas)
        var obstacles: [LayoutRect] = []
        occupied.visit(near: surroundings) { obstacles.append(occupied.rects[$0]); return true }
        var otherPaths: [[LayoutPoint]] = []
        pathAreas.visit(near: surroundings) {
            if $0 != index { otherPaths.append(paths[$0]) }
            return true
        }

        var best = anchor
        var bestCost = Float.infinity
        for (candidate, area) in zip(candidates, areas) {
            let gap = place.gapPenalty(
                SequencePathGeometry.gap(from: paths[index], to: area), labelHeight: label.height
            )
            let distance = SequencePathGeometry.distance(candidate.center, anchor)
                * place.distanceWeight
            func cost(overlap: Float, crossings: Float) -> Float {
                candidate.added(to: overlap + gap + distance + crossings)
            }
            // No part of the cost is negative, so a candidate that is too expensive without
            // the parts that take long to compute is so with them, rounding included.
            guard cost(overlap: 0, crossings: 0) < bestCost,
                let overlap = Self.overlapPenalty(area, obstacles, below: bestCost)
            else { continue }
            let total = cost(
                overlap: overlap, crossings: Self.crossingPenalty(area, otherPaths)
            )
            if total < bestCost {
                bestCost = total
                best = candidate.center
            }
        }
        return best
    }

    /// An area around all of `areas`, with a margin for rounding. It is infinite when one
    /// of them is not finite.
    private static func surroundings(of areas: [LayoutRect]) -> RectIndex.Area {
        var all = RectIndex.Area(
            minX: .infinity, maxX: -.infinity, minY: .infinity, maxY: -.infinity
        )
        for rect in areas {
            let area = RectIndex.Area(rect)
            guard area.minX.isFinite, area.maxX.isFinite, area.minY.isFinite, area.maxY.isFinite
            else {
                return RectIndex.Area(
                    minX: -.infinity, maxX: .infinity, minY: -.infinity, maxY: .infinity
                )
            }
            all.minX = Float.minimum(all.minX, area.minX)
            all.maxX = Float.maximum(all.maxX, area.maxX)
            all.minY = Float.minimum(all.minY, area.minY)
            all.maxY = Float.maximum(all.maxY, area.maxY)
        }
        return RectIndex.Area(
            LayoutRect(
                x: all.minX, y: all.minY, width: all.maxX - all.minX, height: all.maxY - all.minY
            ),
            margin: 1
        )
    }

    /// What it costs to cover something, or nothing when that is `limit` or more.
    private static func overlapPenalty(
        _ area: LayoutRect, _ obstacles: [LayoutRect], below limit: Float
    ) -> Float? {
        var penalty: Float = 0
        var count = 0
        var covered: Float = 0
        for obstacle in obstacles {
            let overlap = LabelPlacement.overlapArea(area, obstacle)
            if overlap > 0 {
                count += 1
                covered += overlap
                penalty = 10_000 + Float(count) * 1_000 + covered * 4
                if penalty >= limit { return nil }
            }
        }
        return penalty
    }

    /// What it costs to stand on the paths of other messages.
    private static func crossingPenalty(_ area: LayoutRect, _ paths: [[LayoutPoint]]) -> Float {
        var count = 0
        for path in paths where SequencePathGeometry.touches(path, area) { count += 1 }
        return count == 0 ? 0 : 1 + Float(count) * 4
    }
}
