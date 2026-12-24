// EdgeOccupancy.swift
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
/// Counts, on a square grid, how much of the drawing the edges routed so far use.
///
/// A path adds weight to every cell it passes and less to the cells around, so that
/// a later edge can tell a free lane from a used one.
struct EdgeOccupancy: Sendable {
    /// Width and height of a cell.
    let cell: Float
    /// Weight by cell. Column and row are packed into one key, which hashes faster
    /// than a pair.
    private var weights: [UInt64: UInt16] = [:]
    /// Points of all paths added so far.
    private var stepCount = 0

    private static let minCell: Float = 8
    /// Points taken from a long segment when a path is scored.
    private static let maxScoreSamples = 32
    /// Points of a path between two checks for a cancelled task.
    private static let stepsPerCancellationCheck = 4096

    init(cell: Float) {
        self.cell = Float.maximum(cell, Self.minCell)
    }

    /// Weight of the cell that holds `point`.
    func weight(at point: LayoutPoint) -> UInt16 {
        let (column, row) = cellIndex(of: point)
        return weights[Self.key(column, row)] ?? 0
    }

    /// Sum of the weights along a path. A long segment is sampled, not followed cell
    /// by cell.
    func scorePath(_ points: [LayoutPoint]) -> Int {
        var score = 0
        for segment in Routing.PathSegments(points) {
            let steps = stepCount(of: segment)
            let stride = steps > Self.maxScoreSamples ? steps / Self.maxScoreSamples : 1
            for step in Swift.stride(from: 0, through: steps, by: stride) {
                score += Int(weight(at: Self.point(on: segment, step: step, of: steps)))
            }
        }
        return score
    }

    /// Number of points along a path that lie in a used cell. Throws
    /// `CancellationError` when the task is cancelled.
    func overlapCount(_ points: [LayoutPoint]) throws -> Int {
        var count = 0
        for segment in Routing.PathSegments(points) {
            let steps = stepCount(of: segment)
            for step in 0...steps {
                if step % Self.stepsPerCancellationCheck == 0 { try Task.checkCancellation() }
                if weight(at: Self.point(on: segment, step: step, of: steps)) > 0 { count += 1 }
            }
        }
        return count
    }

    /// Add the weight of a routed path: 3 on each cell it passes, 2 on the cells
    /// beside it and 1 on those at the corners.
    ///
    /// A path can be millions of units long, because large spacing settings and nested
    /// subgraphs move the nodes far apart. Throws `MermaidError.tooLarge` when the paths
    /// added so far take more than `Limits.maxRouteSteps`, and `CancellationError` when
    /// the task is cancelled.
    mutating func addPath(_ points: [LayoutPoint]) throws {
        for segment in Routing.PathSegments(points) {
            let steps = stepCount(of: segment)
            for step in 0...steps {
                if step % Self.stepsPerCancellationCheck == 0 { try Task.checkCancellation() }
                stepCount += 1
                guard stepCount <= Limits.maxRouteSteps else { throw MermaidError.tooLarge }
                let (column, row) = cellIndex(of: Self.point(on: segment, step: step, of: steps))
                for columnOffset in -1...1 {
                    for rowOffset in -1...1 {
                        let weight = UInt16(3 - abs(columnOffset) - abs(rowOffset))
                        add(weight, to: Self.key(column + columnOffset, row + rowOffset))
                    }
                }
            }
        }
    }

    private mutating func add(_ weight: UInt16, to key: UInt64) {
        let (sum, overflow) = weights[key, default: 0].addingReportingOverflow(weight)
        weights[key] = overflow ? .max : sum
    }

    /// Number of steps that follow a segment in pieces no longer than a cell.
    private func stepCount(of segment: Routing.Segment) -> Int {
        max(Routing.wholeNumber((Routing.length(of: segment) / cell).rounded(.up)), 1)
    }

    private static func point(on segment: Routing.Segment, step: Int, of steps: Int) -> LayoutPoint {
        let t = Float(step) / Float(steps)
        return LayoutPoint(
            x: segment.start.x + (segment.end.x - segment.start.x) * t,
            y: segment.start.y + (segment.end.y - segment.start.y) * t
        )
    }

    private func cellIndex(of point: LayoutPoint) -> (column: Int, row: Int) {
        (Routing.wholeNumber((point.x / cell).rounded(.down)),
         Routing.wholeNumber((point.y / cell).rounded(.down)))
    }

    private static func key(_ column: Int, _ row: Int) -> UInt64 {
        UInt64(UInt32(truncatingIfNeeded: column)) << 32 | UInt64(UInt32(truncatingIfNeeded: row))
    }
}
