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

    /// `PathOutline.pose(of:)` for a single question.
    static func edgeRelativePose(_ path: [LayoutPoint], _ center: LayoutPoint) -> PathPose? {
        PathOutline(path).pose(of: center)
    }

    /// `PathOutline.nearestTangent(to:)` for a single question.
    static func edgeNearestSegmentTangent(
        _ path: [LayoutPoint], _ center: LayoutPoint
    ) -> LayoutPoint? {
        PathOutline(path).nearestTangent(to: center)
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
