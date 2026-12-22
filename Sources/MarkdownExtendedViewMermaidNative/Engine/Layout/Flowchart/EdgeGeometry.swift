// EdgeGeometry.swift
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

/// Geometry that the edge router and the SVG writer must agree on.
enum EdgeGeometry {
    /// How far the arrowhead marker reaches past the end of the path.
    ///
    /// The router shortens a path by this much before the marker is drawn.
    static func arrowheadInset(kind: DiagramKind, arrowhead: EdgeArrowhead?) -> Float {
        guard kind == .class else { return 0 }
        switch arrowhead {
        case .openTriangle: return 17
        case .classDependency: return 5
        case nil: return 4
        }
    }

    /// Shorten `path` at both ends.
    ///
    /// An end stays where it is when its segment is no longer than the inset:
    /// moving it would turn the segment around.
    static func applyingInsets(to path: [LayoutPoint], start: Float, end: Float) -> [LayoutPoint] {
        guard path.count >= 2 else { return path }
        var result = path
        if start > 0 {
            result[0] = moved(result[0], towards: result[1], by: start)
        }
        if end > 0 {
            let last = result.count - 1
            result[last] = moved(result[last], towards: result[last - 1], by: end)
        }
        return result
    }

    /// Move `point` by `inset` towards `neighbour`, unless it would pass it.
    private static func moved(
        _ point: LayoutPoint, towards neighbour: LayoutPoint, by inset: Float
    ) -> LayoutPoint {
        let dx = point.x - neighbour.x
        let dy = point.y - neighbour.y
        let length = (dx * dx + dy * dy).squareRoot()
        guard length > inset else { return point }
        let ratio = inset / length
        return LayoutPoint(x: point.x - dx * ratio, y: point.y - dy * ratio)
    }
}
