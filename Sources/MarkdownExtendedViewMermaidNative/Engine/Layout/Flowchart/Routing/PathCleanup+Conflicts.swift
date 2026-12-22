// PathCleanup+Conflicts.swift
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
    /// A path with its conflicts with other paths.
    struct MeasuredPath {
        var points: [LayoutPoint]
        var crossings: Int
        var overlap: Float
        var length: Float
    }

    /// Something known about every segment of a path.
    ///
    /// The candidates to replace a path have most segments in common with it, and what
    /// is known about those need not be found out again.
    struct SegmentNotes<Note> {
        private let points: [LayoutPoint]
        private let notes: [Note]

        init(_ points: [LayoutPoint], _ note: (Routing.Segment) -> Note) {
            self.points = points
            notes = Routing.PathSegments(points).map(note)
        }

        /// The note about the segment at `index` of `path`, when this path has the same
        /// segment at the same place, counted from its start or from its end.
        @inline(__always)
        func note(ofSegment index: Int, in path: [LayoutPoint]) -> Note? {
            let fromEnd = index + points.count - path.count
            if hasSegment(at: index, equalTo: index, in: path) { return notes[index] }
            if hasSegment(at: fromEnd, equalTo: index, in: path) { return notes[fromEnd] }
            return nil
        }

        @inline(__always)
        private func hasSegment(at own: Int, equalTo index: Int, in path: [LayoutPoint]) -> Bool {
            notes.indices.contains(own)
                && points[own] == path[index] && points[own + 1] == path[index + 1]
        }
    }

    /// Measures a path and the candidates to replace it.
    struct ConflictMeter {
        private struct Conflicts {
            var crossings: Int
            /// Lengths of the overlaps, in the order in which they are added.
            var overlaps: [Float]
        }

        private let known: SegmentNotes<Conflicts>

        init(for points: [LayoutPoint], among others: SegmentIndex) {
            known = SegmentNotes(points) { segment in
                Conflicts(
                    crossings: others.crossings(of: segment),
                    overlaps: others.overlaps(of: segment, skippingSharedEnds: true)
                )
            }
        }

        /// The conflicts of `path` with `others`, or `nil` when it has more than
        /// `maxCrossings`.
        func measure(
            _ path: [LayoutPoint], among others: SegmentIndex, maxCrossings: Int = .max
        ) -> MeasuredPath? {
            guard let crossings = crossings(of: path, among: others, limit: maxCrossings) else { return nil }
            var overlap: Float = 0
            for (index, segment) in Routing.PathSegments(path).enumerated() {
                let lengths = known.note(ofSegment: index, in: path)?.overlaps
                    ?? others.overlaps(of: segment, skippingSharedEnds: true)
                for length in lengths { overlap += length }
            }
            return MeasuredPath(
                points: path, crossings: crossings, overlap: overlap, length: Routing.pathLength(path)
            )
        }

        private func crossings(of path: [LayoutPoint], among others: SegmentIndex, limit: Int) -> Int? {
            // What is known comes first: often it already exceeds the limit.
            var crossings = 0
            for index in path.indices.dropLast() {
                crossings += known.note(ofSegment: index, in: path)?.crossings ?? 0
            }
            if crossings > limit { return nil }
            for (index, segment) in Routing.PathSegments(path).enumerated()
            where known.note(ofSegment: index, in: path) == nil {
                crossings += others.crossings(of: segment, stoppingAbove: limit - crossings)
                if crossings > limit { return nil }
            }
            return crossings
        }
    }

    /// Repeats sweeps over all paths, in each of which a path is judged against those
    /// treated before it.
    ///
    /// Whether a path stays as it is depends on nothing but itself and the paths before
    /// it. When none of them changed since a sweep in the same order kept the path, it
    /// would be kept again and is not judged.
    struct PathSweeper {
        /// The paths in one order.
        struct Order {
            fileprivate let paths: [Int]
            /// How many changes had been made when the path at each place was last kept.
            fileprivate var keptAt: [Int?]

            init(_ paths: some Sequence<Int>) {
                self.paths = Array(paths)
                keptAt = Array(repeating: nil, count: self.paths.count)
            }
        }

        /// The number that the last change of each path has among all changes, from 1.
        private var changedAt: [Int]
        private var changeCount = 0

        init(pathCount: Int) {
            changedAt = Array(repeating: 0, count: pathCount)
        }

        /// Replace every path for which `improve` returns another one, and tell whether
        /// any was replaced.
        mutating func sweep(
            _ order: inout Order, over paths: inout [[LayoutPoint]],
            improve: (_ index: Int, _ path: [LayoutPoint], _ earlier: SegmentIndex) -> [LayoutPoint]?
        ) throws -> Bool {
            let countBefore = changeCount
            var earlier = SegmentIndex()
            var lastChange = 0
            for (place, index) in order.paths.enumerated() {
                try Task.checkCancellation()
                lastChange = max(lastChange, changedAt[index])
                let isUnchanged = order.keptAt[place].map { $0 >= lastChange } ?? false
                if !isUnchanged {
                    if let improved = improve(index, paths[index], earlier) {
                        paths[index] = improved
                        changeCount += 1
                        changedAt[index] = changeCount
                        lastChange = changeCount
                    } else {
                        order.keptAt[place] = changeCount
                    }
                }
                earlier.append(paths[index])
            }
            return changeCount > countBefore
        }
    }
}
