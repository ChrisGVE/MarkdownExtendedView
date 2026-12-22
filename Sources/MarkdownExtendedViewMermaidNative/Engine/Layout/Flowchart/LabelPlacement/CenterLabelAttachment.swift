// CenterLabelAttachment.swift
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

extension LabelPlacement {
    /// Pull labels that are still farther from their edge than the kind allows back
    /// to it, even when they then cover something.
    static func enforceCenterLabelAttachmentCaps(
        _ labels: inout CenterLabels, locked: [Bool], around obstacles: CenterLabelObstacles
    ) throws {
        guard let maxGap = centerLabelAttachmentCap(kind: obstacles.kind) else { return }
        for _ in 0..<2 {
            // The labels moved in this pass still count at their old places.
            let rects = labels.boxes.indices.map { index in
                labels.placed(index).map { $0.box.rect(at: $0.center) }
            }
            for index in labels.boxes.indices where !locked[index] {
                try Task.checkCancellation()
                guard let (box, center) = labels.placed(index), let rect = rects[index] else {
                    continue
                }
                let path = labels.paths[index]
                let gap = polylineRectDistance(path, rect)
                let distance = pointPolylineDistance(center, path)
                if !gap.isFinite || !distance.isFinite { continue }
                if gap <= maxGap + 0.05 && distance <= maxGap + 0.05 { continue }

                let attachment = Attachment(
                    box: box, center: center, path: path, kind: obstacles.kind, maxGap: maxGap,
                    bounds: obstacles.bounds
                )
                labels.centers[index] = attachment.bestCenter { candidate in
                    var covered: Float = 0
                    for obstacle in obstacles.nodes {
                        covered += overlapArea(candidate, obstacle)
                    }
                    for (other, otherRect) in rects.enumerated() where other != index {
                        if let otherRect { covered += overlapArea(candidate, otherRect) }
                    }
                    return covered
                }
            }
        }
    }

    /// A label that has to move back to its edge.
    private struct Attachment {
        let box: LabelBox
        let center: LayoutPoint
        let path: [LayoutPoint]
        let kind: DiagramKind
        let maxGap: Float
        let bounds: Bounds?

        /// The cheapest place on either side of the edge. `coveredArea` tells how much
        /// other nodes and labels cover of a rectangle.
        func bestCenter(coveredArea: (LayoutRect) -> Float) -> LayoutPoint {
            let targetGap = clamp(edgeTargetDistance(kind: kind, box: box), 1.2, maxGap * 0.75)
            let moveWeight: Float = kind == .er ? 0.04 : 0.06
            var best = center
            var bestScore = Float.infinity
            for candidate in candidates(targetGap: targetGap) {
                let rect = box.rect(at: candidate)
                let gap = polylineRectDistance(path, rect)
                if !gap.isFinite { continue }
                let distance = pointPolylineDistance(candidate, path)
                var overlap = coveredArea(rect)
                if let bounds { overlap += outsideArea(rect, bounds) }
                let dx = candidate.x - center.x
                let dy = candidate.y - center.y
                let move = (dx * dx + dy * dy).squareRoot()
                var score = Float.maximum(gap - maxGap, 0) * 32
                score += Float.maximum(distance - maxGap, 0) * 40
                score += abs(gap - targetGap) * 0.9
                score += overlap * 0.06
                score += move * moveWeight
                if score < bestScore {
                    bestScore = score
                    best = candidate
                }
            }
            return best
        }

        private func candidates(targetGap: Float) -> [LayoutPoint] {
            let anchor = edgeLabelAnchor(on: path, nearestTo: center) ?? edgeLabelAnchor(on: path)
            let normalX = -anchor.directionY
            let normalY = anchor.directionX
            let side: Float = (center.x - anchor.x) * normalX + (center.y - anchor.y) * normalY >= 0
                ? 1 : -1
            let offsets = [
                targetGap,
                Float.maximum(targetGap * 0.72, 0.9),
                Float.minimum(targetGap * 1.24, maxGap * 0.92),
                0,
            ]
            var candidates = CandidateCenters(box: box, bounds: bounds)
            for offset in offsets {
                for side in [side, -side] {
                    candidates.add(
                        LayoutPoint(
                            x: anchor.x + normalX * offset * side,
                            y: anchor.y + normalY * offset * side
                        )
                    )
                }
            }
            return candidates.centers + unclampedCenter(notIn: candidates)
        }

        /// The present place, unless it is among `candidates`. It is not moved inside
        /// the bounds.
        private func unclampedCenter(notIn candidates: CandidateCenters) -> [LayoutPoint] {
            var all = CandidateCenters(box: box, bounds: nil, centers: candidates.centers)
            all.add(center)
            return Array(all.centers.dropFirst(candidates.centers.count))
        }
    }
}
