// PathCleanup.swift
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
/// Improvements of the routed paths once all edges have one.
///
/// The router treats one edge after another and cannot move an edge that is already
/// placed. The passes here look at all paths together: they remove crossings, draw
/// edges apart that share a line, straighten needless detours and move paths off
/// nodes. Each takes the paths in the order of `Graph.edges` and changes them in
/// place.
///
/// The passes whose time grows faster than the diagram throw `CancellationError`
/// when the task is cancelled.
enum PathCleanup {
    /// Whether `path` runs into a visible node other than the two it connects.
    static func pathHitsNonEndpointNodes(
        _ path: [LayoutPoint], fromId: String, toId: String, nodes: SortedMap<String, NodeLayout>
    ) -> Bool {
        NodeBoxes(nodes).others(fromId: fromId, toId: toId).areHit(by: path)
    }

    /// The four ways around a rectangle from `start` to `end`, each along three of
    /// its sides.
    static func perimeterRouteCandidates(
        from start: LayoutPoint, to end: LayoutPoint, around outer: Perimeter
    ) -> [[LayoutPoint]] {
        func route(out: Float, along y: Float, back: Float) -> [LayoutPoint] {
            [
                start, LayoutPoint(x: out, y: start.y), LayoutPoint(x: out, y: y),
                LayoutPoint(x: back, y: y), LayoutPoint(x: back, y: end.y), end,
            ]
        }
        return [
            route(out: outer.right, along: outer.bottom, back: outer.left),
            route(out: outer.right, along: outer.top, back: outer.left),
            route(out: outer.left, along: outer.bottom, back: outer.right),
            route(out: outer.left, along: outer.top, back: outer.right),
        ]
    }

    /// The path with the horizontal or vertical segment at `index` moved sideways by
    /// `delta`, or `nil` for a slanted segment.
    static func bumpOrthogonalSegment(
        _ points: [LayoutPoint], at index: Int, by delta: Float
    ) -> [LayoutPoint]? {
        guard index + 1 < points.count else { return nil }
        let a = points[index]
        let b = points[index + 1]
        var bumped: [LayoutPoint] = []
        bumped.reserveCapacity(points.count + 2)
        bumped += points[...index]
        if abs(a.y - b.y) < 1e-3 {
            bumped += [LayoutPoint(x: a.x, y: a.y + delta), LayoutPoint(x: b.x, y: a.y + delta)]
        } else if abs(a.x - b.x) < 1e-3 {
            bumped += [LayoutPoint(x: a.x + delta, y: a.y), LayoutPoint(x: a.x + delta, y: b.y)]
        } else {
            return nil
        }
        bumped += points[(index + 1)...]
        return Routing.compressPath(bumped)
    }

    /// The sides of a rectangle.
    struct Perimeter: Equatable, Sendable {
        var left: Float
        var right: Float
        var top: Float
        var bottom: Float
    }
}
