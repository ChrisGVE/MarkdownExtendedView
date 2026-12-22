// PathPose.swift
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
    /// Where a point lies relative to a path.
    struct PathPose: Equatable {
        /// Position of the nearest point of the path, as a fraction of its length.
        var along: Float
        /// Distance from the path, signed by the side the point is on.
        var signedDistance: Float
    }

    /// The pose of `center`, or `nil` for a path without length.
    static func edgeRelativePose(_ path: [LayoutPoint], _ center: LayoutPoint) -> PathPose? {
        guard path.count >= 2 else { return nil }
        let totalLength = polylinePathLength(path)
        if totalLength <= 1e-6 { return nil }

        var bestSquaredDistance = Float.infinity
        var bestPoint = center
        var bestT: Float = 0
        var bestPrefix: Float = 0
        var bestLength: Float = 1
        var bestDirection = LayoutPoint(x: 1, y: 0)
        var prefix: Float = 0
        for index in 0..<path.count - 1 {
            let start = path[index]
            let dx = path[index + 1].x - start.x
            let dy = path[index + 1].y - start.y
            let length = (dx * dx + dy * dy).squareRoot()
            if length <= 1e-6 { continue }
            let projection = (center.x - start.x) * dx + (center.y - start.y) * dy
            let t = clamp(projection / (length * length), 0, 1)
            let point = LayoutPoint(x: start.x + dx * t, y: start.y + dy * t)
            let offX = center.x - point.x
            let offY = center.y - point.y
            let squaredDistance = offX * offX + offY * offY
            if squaredDistance < bestSquaredDistance {
                bestSquaredDistance = squaredDistance
                bestPoint = point
                bestT = t
                bestPrefix = prefix
                bestLength = length
                bestDirection = LayoutPoint(x: dx / length, y: dy / length)
            }
            prefix += length
        }

        let along = clamp((bestPrefix + bestT * bestLength) / totalLength, 0, 1)
        let normalX = -bestDirection.y
        let normalY = bestDirection.x
        let signedDistance =
            (center.x - bestPoint.x) * normalX + (center.y - bestPoint.y) * normalY
        return PathPose(along: along, signedDistance: signedDistance)
    }

    /// Unit vector along the segment nearest to `center`.
    static func edgeNearestSegmentTangent(
        _ path: [LayoutPoint], _ center: LayoutPoint
    ) -> LayoutPoint? {
        guard path.count >= 2 else { return nil }
        var bestSquaredDistance = Float.infinity
        var best: LayoutPoint?
        for index in 0..<path.count - 1 {
            let start = path[index]
            let dx = path[index + 1].x - start.x
            let dy = path[index + 1].y - start.y
            let squaredLength = dx * dx + dy * dy
            if squaredLength <= 1e-6 { continue }
            let projection = (center.x - start.x) * dx + (center.y - start.y) * dy
            let t = clamp(projection / squaredLength, 0, 1)
            let offX = center.x - (start.x + dx * t)
            let offY = center.y - (start.y + dy * t)
            let squaredDistance = offX * offX + offY * offY
            if squaredDistance < bestSquaredDistance {
                bestSquaredDistance = squaredDistance
                let length = Float.maximum(squaredLength.squareRoot(), 1e-3)
                best = LayoutPoint(x: dx / length, y: dy / length)
            }
        }
        return best
    }

    /// Whether the path covers at least as much width as height.
    static func isWiderThanTall(_ path: [LayoutPoint]) -> Bool {
        let (width, height) = flowchartPathSpan(path)
        return width >= height
    }

    /// Width and height of the area the path covers.
    private static func flowchartPathSpan(
        _ path: [LayoutPoint]
    ) -> (width: Float, height: Float) {
        if path.isEmpty { return (0, 0) }
        var minX = Float.infinity
        var minY = Float.infinity
        var maxX = -Float.infinity
        var maxY = -Float.infinity
        for point in path {
            minX = Float.minimum(minX, point.x)
            minY = Float.minimum(minY, point.y)
            maxX = Float.maximum(maxX, point.x)
            maxY = Float.maximum(maxY, point.y)
        }
        return (Float.maximum(maxX - minX, 0), Float.maximum(maxY - minY, 0))
    }
}
