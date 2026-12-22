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

        var sweeper = PathSweeper(pathCount: routedPoints.count)
        var order = PathSweeper.Order(0..<min(routedPoints.count, graph.edges.count))
        for _ in 0..<maxOverlapPasses {
            let changed = try sweeper.sweep(&order, over: &routedPoints) { index, points, earlier in
                let meter = OverlapMeter(for: points, on: earlier)
                let overlap = meter.overlap(of: points, on: earlier)
                guard overlap >= overlapThreshold else { return nil }
                let edge = graph.edges[index]
                return separatedPath(
                    points, overlap: overlap, meter: meter, earlier: earlier, deltas: deltas,
                    minSegmentLength: minSegmentLength,
                    obstacles: boxes.others(fromId: edge.from, toId: edge.to)
                )
            }
            if !changed { break }
        }
    }

    /// The path with one segment moved so that it shares the least length with the
    /// `earlier` paths, less than the `overlap` it has now, or `nil` when no move helps.
    /// Long segments are tried first.
    private static func separatedPath(
        _ points: [LayoutPoint], overlap currentOverlap: Float, meter: OverlapMeter, earlier: SegmentIndex,
        deltas: [Float], minSegmentLength: Float, obstacles: Obstacles
    ) -> [LayoutPoint]? {
        var bestOverlap = currentOverlap
        var best: [LayoutPoint]?
        let hits = SegmentNotes(points) { obstacles.areHit(by: $0) }
        let segments = Routing.PathSegments(points).enumerated()
            .map { (index: $0.offset, length: Routing.length(of: $0.element)) }
            .sorted { $0.length != $1.length ? $0.length > $1.length : $0.index < $1.index }
        for segment in segments where segment.length >= minSegmentLength {
            for delta in deltas {
                guard let candidate = bumpOrthogonalSegment(points, at: segment.index, by: delta),
                      !obstacles.areHit(by: candidate, known: hits)
                else { continue }
                // The overlap only grows as segments are added, so counting can stop as
                // soon as the candidate has lost.
                let candidateOverlap = meter.overlap(of: candidate, on: earlier) { $0 + overlapGain >= bestOverlap }
                if candidateOverlap + overlapGain < bestOverlap {
                    bestOverlap = candidateOverlap
                    best = candidate
                }
            }
        }
        return best
    }

    /// Measures the length over which a path, and the candidates to replace it, run on
    /// top of others.
    private struct OverlapMeter {
        /// Lengths of the overlaps, in the order in which they are added.
        private let known: SegmentNotes<[Float]>

        init(for points: [LayoutPoint], on others: SegmentIndex) {
            known = SegmentNotes(points) { others.overlaps(of: $0, skippingSharedEnds: false) }
        }

        /// The overlap of `path` with `others`, or of a first part of it for which
        /// `isEnough` holds.
        func overlap(
            of path: [LayoutPoint], on others: SegmentIndex, until isEnough: (Float) -> Bool = { _ in false }
        ) -> Float {
            var overlap: Float = 0
            for (index, segment) in Routing.PathSegments(path).enumerated() {
                let lengths = known.note(ofSegment: index, in: path)
                    ?? others.overlaps(of: segment, skippingSharedEnds: false)
                for length in lengths { overlap += length }
                if isEnough(overlap) { break }
            }
            return overlap
        }
    }
}
