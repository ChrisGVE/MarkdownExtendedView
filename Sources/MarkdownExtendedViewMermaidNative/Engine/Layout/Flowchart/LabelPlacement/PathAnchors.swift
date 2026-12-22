// PathAnchors.swift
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
    /// A point on a path, with the direction of the path there as a unit vector.
    struct PathAnchor: Equatable {
        var x: Float
        var y: Float
        var directionX: Float
        var directionY: Float

        func isSame(as other: PathAnchor) -> Bool {
            abs(x - other.x) <= labelAnchorPositionTolerance
                && abs(y - other.y) <= labelAnchorPositionTolerance
                && abs(directionX - other.directionX) <= labelAnchorDirectionTolerance
                && abs(directionY - other.directionY) <= labelAnchorDirectionTolerance
        }
    }

    /// The points of `path` from which the places for a label are searched, the
    /// preferred ones first.
    ///
    /// - Parameters:
    ///   - center: Where the label is or was meant to be.
    ///   - bundleFraction: Where on the path a label belongs that shares its two
    ///     nodes with other labels.
    ///   - terminalSegments: Whether to include the first and the last segment.
    static func searchAnchors(
        on path: [LayoutPoint], near center: LayoutPoint?, bundleFraction: Float? = nil,
        terminalSegments: Bool
    ) -> [PathAnchor] {
        var anchors: [PathAnchor] = []
        func add(_ anchor: PathAnchor?) {
            guard let anchor, !anchors.contains(where: { $0.isSame(as: anchor) }) else { return }
            anchors.append(anchor)
        }

        if let center { add(edgeLabelAnchor(on: path, nearestTo: center)) }
        if let bundleFraction {
            for delta: Float in [0, -0.08, 0.08] {
                add(edgeLabelAnchor(on: path, atFraction: clamp(bundleFraction + delta, 0.05, 0.95)))
            }
        }
        for fraction in labelAnchorFractions {
            add(edgeLabelAnchor(on: path, atFraction: fraction))
        }
        edgeSegmentAnchors(on: path, maxCount: labelExtraSegmentAnchors).forEach(add)
        if terminalSegments {
            edgeTerminalSegmentAnchors(on: path).forEach(add)
        }
        add(edgeLabelAnchor(on: path))
        return anchors
    }

    /// The middle of the longest segment, the first and the last one left out when
    /// there are others.
    static func edgeLabelAnchor(on path: [LayoutPoint]) -> PathAnchor {
        guard path.count >= 2 else { return PathAnchor(x: 0, y: 0, directionX: 1, directionY: 0) }
        let segmentCount = path.count - 1
        let inner = segmentCount >= 3 ? 1..<segmentCount - 1 : 0..<segmentCount
        let longest = longestSegment(of: path, in: inner)
            ?? longestSegment(of: path, in: 0..<segmentCount) ?? 0
        let (p1, p2) = (path[longest], path[longest + 1])
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        let length = Float.maximum((dx * dx + dy * dy).squareRoot(), 1e-3)
        return PathAnchor(
            x: (p1.x + p2.x) / 2, y: (p1.y + p2.y) / 2,
            directionX: dx / length, directionY: dy / length
        )
    }

    private static func longestSegment(of path: [LayoutPoint], in range: Range<Int>) -> Int? {
        var best: Int?
        var bestSquaredLength: Float = 0
        for index in range {
            let dx = path[index + 1].x - path[index].x
            let dy = path[index + 1].y - path[index].y
            let squaredLength = dx * dx + dy * dy
            if squaredLength > bestSquaredLength {
                bestSquaredLength = squaredLength
                best = index
            }
        }
        return best
    }

    /// The point at `fraction` of the length of the path, the first and the last
    /// segment left out when there are others.
    static func edgeLabelAnchor(on path: [LayoutPoint], atFraction fraction: Float) -> PathAnchor? {
        guard path.count >= 2 else { return nil }
        let segments = anchorSegments(of: path)
        var totalLength: Float = 0
        for index in segments {
            let dx = path[index + 1].x - path[index].x
            let dy = path[index + 1].y - path[index].y
            totalLength += (dx * dx + dy * dy).squareRoot()
        }
        if totalLength <= 1e-3 { return edgeLabelAnchor(on: path) }

        var remaining = totalLength * clamp(fraction, 0, 1)
        for index in segments {
            let start = path[index]
            let dx = path[index + 1].x - start.x
            let dy = path[index + 1].y - start.y
            let length = (dx * dx + dy * dy).squareRoot()
            if length <= 1e-6 { continue }
            if remaining <= length {
                let t = clamp(remaining / length, 0, 1)
                return PathAnchor(
                    x: start.x + dx * t, y: start.y + dy * t,
                    directionX: dx / length, directionY: dy / length
                )
            }
            remaining -= length
        }
        return edgeLabelAnchor(on: path)
    }

    /// The segments that carry labels: all but the first and the last one, or all
    /// of them when there are fewer than three.
    private static func anchorSegments(of path: [LayoutPoint]) -> Range<Int> {
        let segmentCount = path.count - 1
        return segmentCount >= 3 ? 1..<segmentCount - 1 : 0..<segmentCount
    }

    /// The point of the path nearest to `point`.
    static func edgeLabelAnchor(on path: [LayoutPoint], nearestTo point: LayoutPoint) -> PathAnchor? {
        guard path.count >= 2 else { return nil }
        var bestSquaredDistance = Float.infinity
        var best: PathAnchor?
        for index in 0..<path.count - 1 {
            let start = path[index]
            let dx = path[index + 1].x - start.x
            let dy = path[index + 1].y - start.y
            let squaredLength = dx * dx + dy * dy
            if squaredLength <= 1e-6 { continue }
            let projection = (point.x - start.x) * dx + (point.y - start.y) * dy
            let t = clamp(projection / squaredLength, 0, 1)
            let nearestX = start.x + dx * t
            let nearestY = start.y + dy * t
            let offX = point.x - nearestX
            let offY = point.y - nearestY
            let squaredDistance = offX * offX + offY * offY
            if squaredDistance < bestSquaredDistance {
                bestSquaredDistance = squaredDistance
                let length = Float.maximum(squaredLength.squareRoot(), 1e-3)
                best = PathAnchor(
                    x: nearestX, y: nearestY, directionX: dx / length, directionY: dy / length
                )
            }
        }
        return best
    }

    /// The middles of the longest segments that carry labels, longest first.
    private static func edgeSegmentAnchors(
        on path: [LayoutPoint], maxCount: Int
    ) -> [PathAnchor] {
        guard path.count >= 2 else { return [] }
        let middles = anchorSegments(of: path).compactMap { index in
            middle(ofSegment: index, on: path, longerThan: 1)
        }
        return sortedStably(middles, descending: true, by: \.length)
            .prefix(maxCount).map(\.anchor)
    }

    /// The middles of the first and of the last segment.
    private static func edgeTerminalSegmentAnchors(on path: [LayoutPoint]) -> [PathAnchor] {
        guard path.count >= 2 else { return [] }
        return [0, path.count - 2].compactMap { index in
            middle(ofSegment: index, on: path, longerThan: 8)?.anchor
        }
    }

    private static func middle(
        ofSegment index: Int, on path: [LayoutPoint], longerThan minimum: Float
    ) -> (length: Float, anchor: PathAnchor)? {
        let (p1, p2) = (path[index], path[index + 1])
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        let length = (dx * dx + dy * dy).squareRoot()
        if length <= minimum { return nil }
        let anchor = PathAnchor(
            x: (p1.x + p2.x) * 0.5, y: (p1.y + p2.y) * 0.5,
            directionX: dx / length, directionY: dy / length
        )
        return (length, anchor)
    }

    /// For each edge that shares its two nodes with other labelled edges, where on
    /// its path its label belongs, so that these labels do not stack.
    static func edgeLabelBundleFractions(_ edges: [EdgeLayout]) -> [Float?] {
        struct Ends: Hashable {
            var from: String
            var to: String
        }
        var bundles: [Ends: [Int]] = [:]
        for (index, edge) in edges.enumerated() where edge.label != nil {
            bundles[Ends(from: edge.from, to: edge.to), default: []].append(index)
        }
        var fractions = [Float?](repeating: nil, count: edges.count)
        for indices in bundles.values where indices.count > 1 {
            let left: Float = 0.16
            let span: Float = 0.84 - left
            for (rank, edgeIndex) in indices.enumerated() {
                let fraction: Float
                if indices.count == 2 {
                    fraction = rank == 0 ? 0.34 : 0.66
                } else {
                    fraction = left + span * (Float(rank) / Float(indices.count - 1))
                }
                fractions[edgeIndex] = clamp(fraction, 0.05, 0.95)
            }
        }
        return fractions
    }
}
