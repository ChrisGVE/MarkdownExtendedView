// PathCleanup+Overlaps.swift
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
    private static let maxOverlapPasses = 4
    /// Shared length from which two paths are drawn apart.
    private static let overlapThreshold: Float = 0.68
    /// Shared length that a new path must save.
    private static let overlapGain: Float = 0.03

    /// Move segments sideways that run on top of an earlier edge.
    static func deoverlapFlowchartPaths(
        graph: Graph, nodes: SortedMap<String, NodeLayout>, routedPoints: inout [[LayoutPoint]],
        config: LayoutConfig
    ) throws {
        guard graph.edges.count >= 2 else { return }
        let baseDelta = Float.maximum(config.nodeSpacing * 0.25, 8)
        let deltas: [Float] = [1, 1.5, 2, 2.8].flatMap { [baseDelta * $0, -baseDelta * $0] }
        let minSegmentLength = Float.maximum(baseDelta * 1.2, 6)
        let boxes = NodeBoxes(nodes)

        for _ in 0..<maxOverlapPasses {
            var changed = false
            // The segments of all paths before the current one.
            var prior: [Routing.Segment] = []
            for (index, edge) in zip(routedPoints.indices, graph.edges) {
                try Task.checkCancellation()
                let points = routedPoints[index]
                let currentOverlap = overlap(of: points, with: prior)
                if currentOverlap >= overlapThreshold, let separated = separatedPath(
                    points, overlap: currentOverlap, prior: prior, deltas: deltas,
                    minSegmentLength: minSegmentLength,
                    obstacles: boxes.others(fromId: edge.from, toId: edge.to)
                ) {
                    routedPoints[index] = separated
                    changed = true
                }
                prior.append(contentsOf: Routing.PathSegments(routedPoints[index]))
            }
            if !changed { break }
        }
    }

    /// The path with one segment moved so that it shares the least length with
    /// `prior`, less than the `overlap` it has now, or `nil` when no move helps. Long
    /// segments are tried first.
    private static func separatedPath(
        _ points: [LayoutPoint], overlap currentOverlap: Float, prior: [Routing.Segment], deltas: [Float],
        minSegmentLength: Float, obstacles: [LayoutRect]
    ) -> [LayoutPoint]? {
        var bestOverlap = currentOverlap
        var best: [LayoutPoint]?
        let segments = Routing.PathSegments(points).enumerated()
            .map { (index: $0.offset, length: Routing.length(of: $0.element)) }
            .sorted { $0.length != $1.length ? $0.length > $1.length : $0.index < $1.index }
        for segment in segments where segment.length >= minSegmentLength {
            for delta in deltas {
                guard let candidate = bumpOrthogonalSegment(points, at: segment.index, by: delta),
                      !hitsAny(candidate, obstacles)
                else { continue }
                let candidateOverlap = overlap(of: candidate, with: prior)
                if candidateOverlap + overlapGain < bestOverlap {
                    bestOverlap = candidateOverlap
                    best = candidate
                }
            }
        }
        return best
    }

    /// Length over which `path` runs on top of `prior`.
    private static func overlap(of path: [LayoutPoint], with prior: [Routing.Segment]) -> Float {
        var overlap: Float = 0
        for segment in Routing.PathSegments(path) {
            for other in prior {
                overlap += Routing.collinearOverlapLength(segment.start, segment.end, other.start, other.end)
            }
        }
        return overlap
    }
}
