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
        hitsAny(path, NodeBoxes(nodes).others(fromId: fromId, toId: toId))
    }

    static func hitsAny(_ path: [LayoutPoint], _ boxes: [LayoutRect]) -> Bool {
        Routing.PathSegments(path).contains { segment in
            boxes.contains { Routing.segmentIntersectsRect(from: segment.start, to: segment.end, $0) }
        }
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
        var bumped = Array(points[...index])
        if abs(a.y - b.y) < 1e-3 {
            bumped += [LayoutPoint(x: a.x, y: a.y + delta), LayoutPoint(x: b.x, y: a.y + delta)]
        } else if abs(a.x - b.x) < 1e-3 {
            bumped += [LayoutPoint(x: a.x + delta, y: a.y), LayoutPoint(x: a.x + delta, y: b.y)]
        } else {
            return nil
        }
        return Routing.compressPath(bumped + points[(index + 1)...])
    }

    /// The sides of a rectangle.
    struct Perimeter: Equatable, Sendable {
        var left: Float
        var right: Float
        var top: Float
        var bottom: Float
    }

    /// The boxes of the visible nodes, read once from the layout for a whole pass.
    struct NodeBoxes: Sendable {
        private let boxes: [(id: String, box: LayoutRect)]

        init(_ nodes: SortedMap<String, NodeLayout>) {
            boxes = nodes.compactMap { _, node in
                node.hidden || node.anchorSubgraph != nil ? nil : (node.id, Routing.box(of: node))
            }
        }

        /// The boxes of all nodes but the two given, in node order.
        func others(fromId: String, toId: String) -> [LayoutRect] {
            boxes.compactMap { $0.id == fromId || $0.id == toId ? nil : $0.box }
        }

        /// The smallest rectangle around all nodes, moved outwards by `pad`.
        func perimeter(pad: Float) -> Perimeter {
            var result = Perimeter(
                left: .greatestFiniteMagnitude, right: -.greatestFiniteMagnitude,
                top: .greatestFiniteMagnitude, bottom: -.greatestFiniteMagnitude
            )
            for (_, box) in boxes {
                result.left = Float.minimum(result.left, box.x)
                result.right = Float.maximum(result.right, box.x + box.width)
                result.top = Float.minimum(result.top, box.y)
                result.bottom = Float.maximum(result.bottom, box.y + box.height)
            }
            result.left -= pad
            result.right += pad
            result.top -= pad
            result.bottom += pad
            return result
        }
    }

    /// A path with its conflicts with other paths.
    struct MeasuredPath {
        var points: [LayoutPoint]
        var crossings: Int
        var overlap: Float
        var length: Float

        init(_ points: [LayoutPoint], among others: [Routing.Segment]) {
            self.points = points
            (crossings, overlap) = Routing.edgeCrossings(of: points, withExisting: others)
            length = Routing.pathLength(points)
        }
    }
}
