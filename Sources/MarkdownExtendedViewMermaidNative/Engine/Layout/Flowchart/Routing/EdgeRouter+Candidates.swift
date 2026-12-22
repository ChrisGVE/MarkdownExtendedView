// EdgeRouter+Candidates.swift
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
/// The paths that the router tries.
extension EdgeRouter {
    private static let orthogonalStepMinSpacing: Float = 16
    /// Sideways distance, in steps, from which paths close to one end are tried too.
    private static let channelCandidateRatio: Float = 0.75
    private static let backwardMinSpacing: Float = 30

    /// Distance between neighbouring candidates.
    private var step: Float {
        Float.maximum(context.config.nodeSpacing, Self.orthogonalStepMinSpacing) * Routing.routingPadRatio
    }

    /// Distances from the usual place of a crossing piece, near ones first, on
    /// both sides in turn.
    private func offsets(_ steps: ClosedRange<Int>) -> [Float] {
        steps.flatMap { index -> [Float] in
            let delta = step * Float(index)
            return [context.baseOffset + delta, context.baseOffset - delta]
        }
    }

    // MARK: Self loops

    mutating func addSelfLoopCandidates() {
        let pad = Routing.selfLoopPad(config: context.config)
        for path in Routing.selfLoopCandidates(node: context.from, pad: pad) {
            addCandidate(path)
        }
        addCandidate(Routing.selfLoop(node: context.from, direction: context.direction, config: context.config))
    }

    // MARK: Edges between two nodes

    /// Add paths around everything that lies between the ends of a backward edge.
    mutating func addBackwardCandidates(_ ends: RouteEndpoints) {
        let pad = Float.maximum(context.config.nodeSpacing, Self.backwardMinSpacing)
        let left = Float.minimum(ends.start.x, ends.end.x)
        let right = Float.maximum(ends.start.x, ends.end.x)
        let top = Float.minimum(ends.start.y, ends.end.y)
        let bottom = Float.maximum(ends.start.y, ends.end.y)
        // The far sides start at 0, so nothing is tried beyond obstacles that all
        // have negative coordinates.
        var minLeft = Float.greatestFiniteMagnitude
        var maxRight: Float = 0
        var minTop = Float.greatestFiniteMagnitude
        var maxBottom: Float = 0
        for obstacle in context.obstacles
        where obstacle.blocksEdge(fromId: context.fromId, toId: context.toId) {
            let rect = obstacle.rect
            if rect.y < bottom && rect.y + rect.height > top {
                minLeft = Float.minimum(minLeft, rect.x)
                maxRight = Float.maximum(maxRight, rect.x + rect.width)
            }
            if rect.x < right && rect.x + rect.width > left {
                minTop = Float.minimum(minTop, rect.y)
                maxBottom = Float.maximum(maxBottom, rect.y + rect.height)
            }
        }
        if maxRight > 0 { addCandidate(ends.path(crossingAtX: maxRight + pad)) }
        if maxBottom > 0 { addCandidate(ends.path(crossingAtY: maxBottom + pad)) }
        if minTop < Float.greatestFiniteMagnitude { addCandidate(ends.path(crossingAtY: minTop - pad)) }
        if minLeft < Float.greatestFiniteMagnitude { addCandidate(ends.path(crossingAtX: minLeft - pad)) }
    }

    /// Add the straight line between the stubs. A backward edge with both ends on
    /// the same side is meant to run around the outside, and gets it only when the
    /// line is horizontal or vertical.
    mutating func addDirectCandidate(_ ends: RouteEndpoints, isBackward: Bool) {
        let isAxisAligned = abs(ends.routeStart.x - ends.routeEnd.x) <= 1e-3
            || abs(ends.routeStart.y - ends.routeEnd.y) <= 1e-3
        if isAxisAligned || !(isBackward && context.startSide == context.endSide) {
            addCandidate([ends.routeStart, ends.routeEnd])
        }
    }

    /// Add the two paths that pass the place reserved for the label on either side.
    mutating func addLabelDetourCandidates(_ ends: RouteEndpoints) {
        guard let zone = context.preferredLabelZone else { return }
        let start = ends.routeStart
        let end = ends.routeEnd
        if Routing.isHorizontal(context.direction) {
            let isForward = end.x >= start.x
            let near = isForward ? zone.x : zone.x + zone.width
            let far = isForward ? zone.x + zone.width : zone.x
            for y in [zone.y, zone.y + zone.height] {
                addCandidate([
                    start, LayoutPoint(x: near, y: start.y), LayoutPoint(x: near, y: y),
                    LayoutPoint(x: far, y: y), LayoutPoint(x: far, y: end.y), end,
                ])
            }
        } else {
            let isForward = end.y >= start.y
            let near = isForward ? zone.y : zone.y + zone.height
            let far = isForward ? zone.y + zone.height : zone.y
            for x in [zone.x, zone.x + zone.width] {
                addCandidate([
                    start, LayoutPoint(x: start.x, y: near), LayoutPoint(x: x, y: near),
                    LayoutPoint(x: x, y: far), LayoutPoint(x: end.x, y: far), end,
                ])
            }
        }
    }

    /// Add the two paths through the centre of the label.
    mutating func addLabelCenterCandidates(_ ends: RouteEndpoints) {
        guard let via = context.preferredLabelCenter else { return }
        let start = ends.routeStart
        let end = ends.routeEnd
        addCandidate([
            start, LayoutPoint(x: via.x, y: start.y), via, LayoutPoint(x: via.x, y: end.y), end,
        ])
        addCandidate([
            start, LayoutPoint(x: start.x, y: via.y), via, LayoutPoint(x: end.x, y: via.y), end,
        ])
    }

    /// Add paths with two turns that cross half way, at growing distances from the
    /// middle. Backward edges and edges in crowded diagrams also get some that cross
    /// close to one end.
    mutating func addOrthogonalCandidates(_ ends: RouteEndpoints, isBackward: Bool) {
        let start = ends.routeStart
        let end = ends.routeEnd
        let runsAlongX = Routing.isHorizontal(context.direction)
        let sideways = runsAlongX ? abs(end.y - start.y) : abs(end.x - start.x)
        let useChannels = (sideways > step * Self.channelCandidateRatio && context.obstacles.count > 10)
            || isBackward
            || (context.startSide == context.endSide && context.obstacles.count > 4)
        for (rank, offset) in ([context.baseOffset] + offsets(1...6)).enumerated() {
            let middleX = (start.x + end.x) / 2 + offset
            let middleY = (start.y + end.y) / 2 + offset
            let isNear = useChannels && rank <= 3
            if runsAlongX {
                addCandidate(ends.path(crossingAtX: middleX))
                addCandidate(ends.path(crossingAtY: middleY))
                if isNear {
                    addCandidate(ends.path(crossingAtX: start.x + offset))
                    addCandidate(ends.path(crossingAtX: end.x + offset))
                }
            } else {
                addCandidate(ends.path(crossingAtY: middleY))
                addCandidate(ends.path(crossingAtX: middleX))
                if isNear {
                    addCandidate(ends.path(crossingAtY: start.y + offset))
                    addCandidate(ends.path(crossingAtY: end.y + offset))
                }
            }
        }
    }

    /// Add paths that cross further from the middle than the first ones.
    mutating func addWideCandidates(_ ends: RouteEndpoints) {
        for offset in offsets(7...9) {
            if Routing.isHorizontal(context.direction) {
                addCandidate(ends.path(crossingAtX: (ends.routeStart.x + ends.routeEnd.x) / 2 + offset))
            } else {
                addCandidate(ends.path(crossingAtY: (ends.routeStart.y + ends.routeEnd.y) / 2 + offset))
            }
        }
    }

    /// Search the grid for a path, and a coarser grid when the result is not clean.
    mutating func addGridCandidates(_ ends: RouteEndpoints, grid: RoutingGrid) {
        var isClean = false
        if let path = Routing.routeEdgeWithGrid(
            context: context, grid: grid, occupancy: occupancy, from: ends.routeStart, to: ends.routeEnd
        ) {
            let count = candidates.count
            addCandidate(path)
            // An unusable path counts as clean: a coarser grid would not help.
            isClean = candidates.count == count || candidates.last.map(Self.isClean) ?? true
        }
        guard !isClean, context.coarseGridRetry,
              let coarseGrid = Routing.buildFallbackRoutingGrid(
                obstacles: context.obstacles, config: context.config, baseCell: grid.cell
              ),
              let path = Routing.routeEdgeWithGrid(
                context: context, grid: coarseGrid, occupancy: occupancy,
                from: ends.routeStart, to: ends.routeEnd
              )
        else { return }
        addCandidate(path)
    }
}
