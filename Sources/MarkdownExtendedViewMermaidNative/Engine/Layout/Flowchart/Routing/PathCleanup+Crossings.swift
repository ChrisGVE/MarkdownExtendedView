// PathCleanup+Crossings.swift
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
    private static let maxCrossingPasses = 3

    /// Move segments sideways where that removes crossings with other edges.
    ///
    /// Entity-relationship and state diagrams may also send an edge around the whole
    /// drawing.
    static func reduceOrthogonalPathCrossings(
        graph: Graph, nodes: SortedMap<String, NodeLayout>, routedPoints: inout [[LayoutPoint]],
        config: LayoutConfig
    ) throws {
        guard graph.edges.count >= 2 else { return }
        let baseDelta = Float.maximum(config.nodeSpacing * 0.22, 8)
        let boxes = NodeBoxes(nodes)
        let mayUsePerimeter = graph.kind == .er || graph.kind == .state
        let reducer = CrossingReducer(
            edges: graph.edges,
            boxes: boxes,
            deltas: [1, 1.5, 2, 3, 4].flatMap { [baseDelta * $0, -baseDelta * $0] },
            perimeter: mayUsePerimeter
                ? boxes.perimeter(pad: Float.maximum(config.nodeSpacing * 0.8, 24)) : nil
        )
        let paths = 0..<min(routedPoints.count, graph.edges.count)
        var sweeper = PathSweeper(pathCount: routedPoints.count)
        var forward = PathSweeper.Order(paths)
        var backward = PathSweeper.Order(paths.reversed())
        for _ in 0..<maxCrossingPasses {
            let changedForward = try sweeper.sweep(&forward, over: &routedPoints, improve: reducer.improvedPath)
            let changedBackward = try sweeper.sweep(&backward, over: &routedPoints, improve: reducer.improvedPath)
            if !changedForward && !changedBackward { break }
        }
    }
}

/// Finds paths with fewer crossings.
private struct CrossingReducer {
    let edges: [Edge]
    let boxes: PathCleanup.NodeBoxes
    /// Distances by which a segment is moved.
    let deltas: [Float]
    /// The rectangle to go around, when that is allowed.
    let perimeter: PathCleanup.Perimeter?

    /// A path may grow by these factors, depending on the crossings it saves.
    private static let maxLengthRatioHard: Float = 2.8
    private static let maxLengthRatioNoGain: Float = 1.12
    private static let maxLengthRatioOneGain: Float = 1.8
    private static let maxLengthRatioMultiGain: Float = 2.6
    /// Overlaps that differ by less than this count as equal.
    private static let overlapTolerance: Float = 0.05

    /// A path to replace `points`, the path of the edge at `edgeIndex`, by one that crosses
    /// the `earlier` paths less, or `nil` when there is none.
    func improvedPath(
        forEdgeAt edgeIndex: Int, points: [LayoutPoint], earlier: PathCleanup.SegmentIndex
    ) -> [LayoutPoint]? {
        let meter = PathCleanup.ConflictMeter(for: points, among: earlier)
        guard let baseline = meter.measure(points, among: earlier), baseline.crossings > 0 else { return nil }
        let edge = edges[edgeIndex]
        let obstacles = boxes.others(fromId: edge.from, toId: edge.to)
        let hits = PathCleanup.SegmentNotes(points) { obstacles.areHit(by: $0) }
        var best = baseline

        /// The conflicts of a candidate, or `nil` when it is out of the question.
        func measure(_ candidate: [LayoutPoint]) -> PathCleanup.MeasuredPath? {
            if obstacles.areHit(by: candidate, known: hits)
                || Routing.pathLength(candidate) > baseline.length * Self.maxLengthRatioHard { return nil }
            return meter.measure(candidate, among: earlier, maxCrossings: best.crossings)
        }

        for index in 0..<(points.count - 1) {
            for delta in deltas {
                guard let candidate = PathCleanup.bumpOrthogonalSegment(points, at: index, by: delta),
                      let measured = measure(candidate)
                else { continue }
                if isBetter(measured, than: best) { best = measured }
            }
        }
        if let perimeter, let start = points.first, let end = points.last {
            for route in PathCleanup.perimeterRouteCandidates(from: start, to: end, around: perimeter) {
                guard let measured = measure(Routing.compressPath(route)),
                      isAcceptable(measured, insteadOf: baseline)
                else { continue }
                if isBetter(measured, than: best) { best = measured }
            }
        }

        let isGain = best.crossings < baseline.crossings
            || (best.crossings == baseline.crossings && best.overlap + Self.overlapTolerance < baseline.overlap)
        return isGain && isAcceptable(best, insteadOf: baseline) ? best.points : nil
    }

    private func isBetter(
        _ path: PathCleanup.MeasuredPath, than best: PathCleanup.MeasuredPath
    ) -> Bool {
        guard path.crossings == best.crossings else { return path.crossings < best.crossings }
        return path.overlap + Self.overlapTolerance < best.overlap
            || (abs(path.overlap - best.overlap) <= Self.overlapTolerance && path.length + 1 < best.length)
    }

    /// Whether `path` is short enough for the number of crossings it saves.
    private func isAcceptable(
        _ path: PathCleanup.MeasuredPath, insteadOf baseline: PathCleanup.MeasuredPath
    ) -> Bool {
        let ratio: Float
        switch baseline.crossings - path.crossings {
        case 2...: ratio = Self.maxLengthRatioMultiGain
        case 1: ratio = Self.maxLengthRatioOneGain
        default: ratio = Self.maxLengthRatioNoGain
        }
        return path.length <= baseline.length * ratio
    }
}
