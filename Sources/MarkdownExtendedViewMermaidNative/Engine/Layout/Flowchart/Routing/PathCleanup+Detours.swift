// PathCleanup+Detours.swift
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
    /// Nodes that one path is led around at most.
    private static let maxDetoursPerPath = 4

    /// Lead paths around nodes that they run into.
    static func detourFlowchartPathsAroundNonEndpointNodes(
        graph: Graph, nodes: SortedMap<String, NodeLayout>, routedPoints: inout [[LayoutPoint]],
        config: LayoutConfig
    ) throws {
        let clearance = Float.maximum(config.nodeSpacing * 0.12, 8)
        let boxes = NodeBoxes(nodes)
        for (index, edge) in zip(routedPoints.indices, graph.edges) {
            try Task.checkCancellation()
            let obstacles = boxes.others(fromId: edge.from, toId: edge.to)
            for _ in 0..<maxDetoursPerPath {
                let points = routedPoints[index]
                guard let hit = firstNodeHit(points, obstacles) else { break }
                var best: [LayoutPoint]?
                var bestCost = Float.infinity
                for candidate in nodeDetourCandidates(points, around: hit, clearance: clearance)
                where !hitsAny(candidate, obstacles) {
                    let cost = Routing.pathLength(candidate) + Float(Routing.pathBendCount(candidate)) * clearance
                    if cost < bestCost {
                        bestCost = cost
                        best = candidate
                    }
                }
                guard let best else { break }
                routedPoints[index] = best
            }
        }
    }

    /// The part of a path between the first and the last segment that run into a
    /// node, with the rectangle around the nodes that they touch.
    private struct NodeHit {
        var firstSegment: Int
        var lastSegment: Int
        var box: LayoutRect
    }

    private static func firstNodeHit(_ path: [LayoutPoint], _ obstacles: [LayoutRect]) -> NodeHit? {
        var hit: NodeHit?
        for (index, segment) in Routing.PathSegments(path).enumerated() {
            for box in obstacles
            where Routing.segmentIntersectsRect(from: segment.start, to: segment.end, box) {
                // The first box is also merged with itself. This is not idle: it rounds
                // the size in the same way as every other merge does.
                let merged = merge(hit?.box ?? box, box)
                hit = NodeHit(firstSegment: hit?.firstSegment ?? index, lastSegment: index, box: merged)
            }
        }
        return hit
    }

    private static func merge(_ a: LayoutRect, _ b: LayoutRect) -> LayoutRect {
        let left = Float.minimum(a.x, b.x)
        let top = Float.minimum(a.y, b.y)
        let right = Float.maximum(a.x + a.width, b.x + b.width)
        let bottom = Float.maximum(a.y + a.height, b.y + b.height)
        return LayoutRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// The path with the part that runs into nodes replaced by each way around them.
    private static func nodeDetourCandidates(
        _ path: [LayoutPoint], around hit: NodeHit, clearance: Float
    ) -> [[LayoutPoint]] {
        guard hit.firstSegment + 1 < path.count, hit.lastSegment + 1 < path.count else { return [] }
        let outer = Perimeter(
            left: hit.box.x - clearance,
            right: hit.box.x + hit.box.width + clearance,
            top: hit.box.y - clearance,
            bottom: hit.box.y + hit.box.height + clearance
        )
        let entry = path[hit.firstSegment]
        let exit = path[hit.lastSegment + 1]
        return perimeterRouteCandidates(from: entry, to: exit, around: outer).map { route in
            Routing.compressPath(
                path[...hit.firstSegment] + route.dropFirst().dropLast() + path[(hit.lastSegment + 1)...]
            )
        }
    }
}
