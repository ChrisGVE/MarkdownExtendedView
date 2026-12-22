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
        let order = Array(0..<min(routedPoints.count, graph.edges.count))
        for _ in 0..<maxCrossingPasses {
            let changedForward = try reducer.sweep(order, &routedPoints)
            let changedBackward = try reducer.sweep(order.reversed(), &routedPoints)
            if !changedForward && !changedBackward { break }
        }
    }
}

/// Replaces paths one at a time, judging each against those treated before it.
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

    /// Treat the paths in `order` and return whether any changed.
    func sweep(_ order: [Int], _ routedPoints: inout [[LayoutPoint]]) throws -> Bool {
        var changed = false
        var existing: [Routing.Segment] = []
        for index in order {
            try Task.checkCancellation()
            if let improved = improvedPath(for: routedPoints[index], edge: edges[index], existing: existing) {
                routedPoints[index] = improved
                changed = true
            }
            existing.append(contentsOf: Routing.PathSegments(routedPoints[index]))
        }
        return changed
    }

    private func improvedPath(
        for points: [LayoutPoint], edge: Edge, existing: [Routing.Segment]
    ) -> [LayoutPoint]? {
        let baseline = PathCleanup.MeasuredPath(points, among: existing)
        guard baseline.crossings > 0 else { return nil }
        let obstacles = boxes.others(fromId: edge.from, toId: edge.to)
        var best = baseline

        for index in 0..<(points.count - 1) {
            for delta in deltas {
                guard let candidate = PathCleanup.bumpOrthogonalSegment(points, at: index, by: delta),
                      !PathCleanup.hitsAny(candidate, obstacles)
                else { continue }
                let measured = PathCleanup.MeasuredPath(candidate, among: existing)
                if measured.length > baseline.length * Self.maxLengthRatioHard { continue }
                if isBetter(measured, than: best) { best = measured }
            }
        }
        if let perimeter, let start = points.first, let end = points.last {
            for route in PathCleanup.perimeterRouteCandidates(from: start, to: end, around: perimeter) {
                let candidate = Routing.compressPath(route)
                if PathCleanup.hitsAny(candidate, obstacles) { continue }
                let measured = PathCleanup.MeasuredPath(candidate, among: existing)
                if measured.length > baseline.length * Self.maxLengthRatioHard
                    || !isAcceptable(measured, insteadOf: baseline) { continue }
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
