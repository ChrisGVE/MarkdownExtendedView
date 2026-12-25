// SequenceLabelSearch.swift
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

/// Finds a place for the labels of messages, one after the other.
///
/// It tries a fixed set of places around the message and takes the cheapest. To cover
/// something costs most, then to touch the own path or to be far from it.
struct SequenceLabelSearch {
    /// The paths of all messages.
    let paths: [[LayoutPoint]]
    let fontSize: Float
    /// What a label should not cover, the labels placed so far included.
    private(set) var occupied: RectIndex
    /// The area of every path.
    let pathAreas: RectIndex

    init(paths: [[LayoutPoint]], occupied: [LayoutRect], fontSize: Float) {
        self.paths = paths
        self.fontSize = fontSize
        self.occupied = RectIndex(occupied)
        pathAreas = RectIndex(paths.map { Self.area(around: $0) })
    }

    /// Let the labels that follow avoid `rect`.
    mutating func occupy(_ rect: LayoutRect) {
        occupied.append(rect)
    }

    private static func area(around path: [LayoutPoint]) -> LayoutRect {
        guard path.count >= 2 else { return LayoutRect(x: 0, y: 0, width: 0, height: 0) }
        let minX = path.reduce(.infinity) { Float.minimum($0, $1.x) }
        let minY = path.reduce(.infinity) { Float.minimum($0, $1.y) }
        let maxX = path.reduce(-.infinity) { Float.maximum($0, $1.x) }
        let maxY = path.reduce(-.infinity) { Float.maximum($0, $1.y) }
        return LayoutRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// A place that a label can take, with what it costs besides covering something and
    /// besides the distances that `cheapest` measures.
    struct Candidate {
        var center: LayoutPoint
        /// Cost of the distance from the path or from the best place.
        var distanceCost: Float
        /// How many steps the place lies along the path, in either direction.
        var shift: Float = 0
        /// Whether it is below a horizontal message, close to the next row.
        var isBelow = false

        /// `cost` with that of the candidate added. The sum is rounded after each part, so
        /// the order matters.
        func added(to cost: Float) -> Float {
            var cost = cost + distanceCost
            // To move away from the path is cheaper than a large shift.
            cost += shift * 0.22
            cost += shift * shift * 0.95
            if shift > 1.2 { cost += (shift - 1.2) * 3.2 }
            return isBelow ? cost + 0.3 : cost
        }
    }

    // MARK: Middle of a message

    /// The best centre for a label in the middle of the message at `index`.
    ///
    /// Such a label moves along the path before it moves away from it.
    func centerAnchor(for label: TextBlock, at index: Int) -> LayoutPoint {
        let path = paths[index]
        let (anchor, direction) = SequencePathGeometry.midpoint(of: path)
        let normalStep = Float.maximum(label.height * 0.5 + SequenceLabelPlace.center.padding.y, 6)
        let tangentStep = Float.maximum(label.width + fontSize * 0.35, 10) * 0.24
        let isHorizontal = abs(direction.x) > abs(direction.y)

        var candidates: [Candidate] = []
        for band in Self.centerBands {
            for along in band.along {
                for away in band.away {
                    let center = Self.point(
                        anchor, direction, along: (tangentStep, along), away: (normalStep, away)
                    )
                    candidates.append(Candidate(
                        center: center,
                        distanceCost: SequencePathGeometry.distance(center, toPath: path) * 0.045,
                        shift: abs(along), isBelow: isHorizontal && center.y > anchor.y
                    ))
                }
            }
        }
        return cheapest(candidates, for: label, .center, anchor: anchor, at: index)
    }

    /// Candidates are combinations of a shift along the path and one away from it, both
    /// in steps that depend on the size of the label.
    private static let centerBands: [(along: [Float], away: [Float])] = {
        let near: [Float] = [
            0, -0.25, 0.25, -0.55, 0.55, -0.95, 0.95, -1.45, 1.45, -2.1, 2.1, -2.9, 2.9, -3.8,
            3.8, -4.9, 4.9, -6.2, 6.2,
        ]
        let wide: [Float] = [
            0, -0.35, 0.35, -0.75, 0.75, -1.3, 1.3, -2, 2, -2.9, 2.9, -4, 4, -5.3, 5.3, -6.8,
            6.8, -8.4, 8.4,
        ]
        return [
            (near, [-1.2, 1.2, -1.35, 1.35, -1.5, 1.5]),
            (near, [-1.05, 1.05, -1.8, 1.8, -2.25, 2.25]),
            (wide, [-0.9, 0.9, -2.7, 2.7, -3.4, 3.4, -4.4, 4.4, -5.8, 5.8, -7.4, 7.4]),
        ]
    }()

    // MARK: Ends of a message

    /// The best centre for a label at the start or the end of the message at `index`, or
    /// nothing when its path has no direction there.
    func endpointAnchor(for label: TextBlock, atStart: Bool, at index: Int) -> LayoutPoint? {
        guard let (anchor, direction) = endpointBase(of: paths[index], atStart: atStart) else {
            return nil
        }
        let step = Float.maximum(fontSize * 0.45, 6)
        var candidates: [Candidate] = []
        for along in [0, 0.6, -0.6, 1.2, -1.2, 2, -2, 2.9, -2.9] as [Float] {
            for away in [0.35, -0.35, 0.75, -0.75, 1.1, -1.1, 1.45, -1.45, 1.8, -1.8] as [Float] {
                let center = Self.point(
                    anchor, direction, along: (step, along), away: (step, away)
                )
                candidates.append(Candidate(
                    center: center,
                    distanceCost: SequencePathGeometry.distance(center, anchor) * 0.05
                ))
            }
        }
        return cheapest(candidates, for: label, .endpoint, anchor: anchor, at: index)
    }

    /// The point near an end of the path where its label belongs, and the direction from
    /// that end into the path.
    private func endpointBase(
        of path: [LayoutPoint], atStart: Bool
    ) -> (LayoutPoint, SequencePathGeometry.Direction)? {
        guard path.count >= 2 else { return nil }
        let end = atStart ? path[0] : path[path.count - 1]
        let next = atStart ? path[1] : path[path.count - 2]
        let dx = next.x - end.x
        let dy = next.y - end.y
        let length = (dx * dx + dy * dy).squareRoot()
        if length <= Float.ulpOfOne { return nil }
        let direction = SequencePathGeometry.Direction(x: dx / length, y: dy / length)
        let offset = Float.maximum(fontSize * 0.45, 6)
        let anchor = LayoutPoint(
            x: end.x + direction.x * offset * 1.4, y: end.y + direction.y * offset * 1.4
        )
        return (anchor, direction)
    }

    /// The point some steps along `direction` and some steps to its side.
    private static func point(
        _ anchor: LayoutPoint, _ direction: SequencePathGeometry.Direction,
        along: (step: Float, count: Float), away: (step: Float, count: Float)
    ) -> LayoutPoint {
        LayoutPoint(
            x: anchor.x + direction.x * along.step * along.count
                + -direction.y * away.step * away.count,
            y: anchor.y + direction.y * along.step * along.count
                + direction.x * away.step * away.count
        )
    }
}
