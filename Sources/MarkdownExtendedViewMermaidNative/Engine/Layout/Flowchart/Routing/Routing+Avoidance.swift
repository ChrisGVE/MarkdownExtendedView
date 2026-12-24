// Routing+Avoidance.swift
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
extension Routing {
    private static let selfLoopMinSpacing: Float = 20

    /// Find the path of an edge, from the outline of its source to that of its target.
    ///
    /// The path avoids the obstacles and labels of `context`, the edges in `existing`
    /// and used cells of `occupancy`, in that order of importance.
    ///
    /// - Parameters:
    ///   - occupancy: Lanes used by earlier edges, or `nil` when they are not tracked.
    ///   - grid: The grid for the obstacles of `context`, or `nil` to use simple paths
    ///     only.
    ///   - existing: Segments of the earlier edges.
    /// - Throws: `CancellationError` when the task is cancelled.
    static func routeEdgeWithAvoidance(
        context: RouteContext, occupancy: EdgeOccupancy?, grid: RoutingGrid?, existing: [Segment]
    ) throws -> [LayoutPoint] {
        try Task.checkCancellation()
        var router = EdgeRouter(context: context, occupancy: occupancy, existing: existing)
        if context.fromId == context.toId {
            router.addSelfLoopCandidates()
            guard let best = router.bestPath() else {
                return selfLoop(node: context.from, direction: context.direction, config: context.config)
            }
            return finish(compressPath(best), context: context)
        }

        let ends = RouteEndpoints(context: context)
        if context.fastRoute {
            return finish(
                compressPath([ends.start, ends.routeStart, ends.routeEnd, ends.end]), context: context
            )
        }
        let isBackward = edgeSides(from: context.from, to: context.to, direction: context.direction).isBackward
        if isBackward { router.addBackwardCandidates(ends) }
        router.addDirectCandidate(ends, isBackward: isBackward)
        router.addLabelDetourCandidates(ends)
        router.addLabelCenterCandidates(ends)
        router.addOrthogonalCandidates(ends, isBackward: isBackward)

        let needsDetour = try router.needsDetour()
        if needsDetour || !router.hasUnobstructedCandidate { router.addWideCandidates(ends) }
        if let grid, needsDetour || !router.hasUnobstructedCandidate {
            router.addGridCandidates(ends, grid: grid)
        }
        let best = router.bestPath() ?? [ends.routeStart, ends.routeEnd]
        return finish([ends.start] + best + [ends.end], context: context)
    }

    /// Bend a path through the centre of its label if the context asks for it, tidy it
    /// and make room for the arrowheads.
    private static func finish(_ path: [LayoutPoint], context: RouteContext) -> [LayoutPoint] {
        var path = path
        if context.forcePreferredLabelVia, let via = context.preferredLabelCenter {
            insertLabelViaPoint(via, into: &path)
        }
        return EdgeGeometry.applyingInsets(
            to: compressPath(path), start: context.startInset, end: context.endInset
        )
    }

    /// How far a self loop reaches out from its node.
    static func selfLoopPad(config: LayoutConfig) -> Float {
        Float.maximum(config.nodeSpacing, selfLoopMinSpacing) * routingPadRatio
    }

    /// The usual loop of an edge that returns to its own node: out on the right, or
    /// below the node when ranks run vertically.
    static func selfLoop(node: NodeLayout, direction: Direction, config: LayoutConfig) -> [LayoutPoint] {
        let pad = selfLoopPad(config: config)
        let centerX = node.x + node.width / 2
        let centerY = node.y + node.height / 2
        let right = node.x + node.width
        let bottom = node.y + node.height
        if direction.isHorizontal {
            return [
                LayoutPoint(x: right, y: centerY),
                LayoutPoint(x: right + pad, y: centerY),
                LayoutPoint(x: right + pad, y: node.y - pad),
                LayoutPoint(x: centerX, y: node.y - pad),
                LayoutPoint(x: centerX, y: node.y),
            ]
        }
        return [
            LayoutPoint(x: centerX, y: bottom),
            LayoutPoint(x: centerX, y: bottom + pad),
            LayoutPoint(x: right + pad, y: bottom + pad),
            LayoutPoint(x: right + pad, y: centerY),
            LayoutPoint(x: right, y: centerY),
        ]
    }

    /// The loops around each corner of `node`, in both senses.
    static func selfLoopCandidates(node: NodeLayout, pad: Float) -> [[LayoutPoint]] {
        let centerX = node.x + node.width / 2
        let centerY = node.y + node.height / 2
        let left = node.x
        let right = node.x + node.width
        let top = node.y
        let bottom = node.y + node.height

        /// The loop from the middle of a vertical side, at `x`, to that of a
        /// horizontal side, at `y`.
        func corner(x: Float, outerX: Float, y: Float, outerY: Float) -> [LayoutPoint] {
            [
                LayoutPoint(x: x, y: centerY), LayoutPoint(x: outerX, y: centerY),
                LayoutPoint(x: outerX, y: outerY),
                LayoutPoint(x: centerX, y: outerY), LayoutPoint(x: centerX, y: y),
            ]
        }
        let topRight = corner(x: right, outerX: right + pad, y: top, outerY: top - pad)
        let bottomRight = corner(x: right, outerX: right + pad, y: bottom, outerY: bottom + pad)
        let topLeft = corner(x: left, outerX: left - pad, y: top, outerY: top - pad)
        let bottomLeft = corner(x: left, outerX: left - pad, y: bottom, outerY: bottom + pad)
        return [
            topRight, bottomRight, topLeft, bottomLeft,
            topRight.reversed(), topLeft.reversed(), bottomRight.reversed(), bottomLeft.reversed(),
        ]
    }
}
