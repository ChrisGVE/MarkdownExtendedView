// Routing+Ports.swift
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
/// Position of the points at which edges touch their nodes.
extension Routing {
    private static let portStubRatio: Float = 0.35
    /// Longest stub as a part of the smallest side of the two nodes.
    private static let portStubSizeCapRatio: Float = 0.35
    /// Longest stub when a node has no size.
    private static let portStubDefaultMax: Float = 18
    private static let portStubMin: Float = 6
    private static let portStubMax: Float = 22

    /// Move `point` along `side` by `offset`.
    static func applyPortOffset(to point: LayoutPoint, side: EdgeSide, offset: Float) -> LayoutPoint {
        side.isVertical
            ? LayoutPoint(x: point.x, y: point.y + offset)
            : LayoutPoint(x: point.x + offset, y: point.y)
    }

    /// Length of the straight stub that an edge has at each node.
    static func portStubLength(config: LayoutConfig, from: NodeLayout, to: NodeLayout) -> Float {
        let base = config.nodeSpacing * portStubRatio
        let smallestSide = Float.minimum(
            Float.minimum(from.width, from.height), Float.minimum(to.width, to.height)
        )
        let sizeCap = smallestSide * portStubSizeCapRatio
        let longest = sizeCap.isFinite && sizeCap > 0 ? sizeCap : portStubDefaultMax
        return clamp(Float.minimum(base, longest), from: portStubMin, to: portStubMax)
    }

    /// The far end of a stub that leaves `side` at `point`.
    static func portStubPoint(from point: LayoutPoint, side: EdgeSide, length: Float) -> LayoutPoint {
        switch side {
        case .left: return LayoutPoint(x: point.x - length, y: point.y)
        case .right: return LayoutPoint(x: point.x + length, y: point.y)
        case .top: return LayoutPoint(x: point.x, y: point.y - length)
        case .bottom: return LayoutPoint(x: point.x, y: point.y + length)
        }
    }

    /// Where a straight line from `remote` to the centre of `node` crosses the line
    /// of `side`: the best port for the edge, as a coordinate along that side.
    static func idealPortPosition(remote: LayoutPoint, node: NodeLayout, side: EdgeSide) -> Float {
        let cx = node.x + node.width / 2
        let cy = node.y + node.height / 2
        if side.isVertical {
            let edgeX = side == .left ? node.x : node.x + node.width
            let dx = cx - remote.x
            if abs(dx) < 1 { return cy }
            let t = (edgeX - remote.x) / dx
            return remote.y + t * (cy - remote.y)
        }
        let edgeY = side == .top ? node.y : node.y + node.height
        let dy = cy - remote.y
        if abs(dy) < 1 { return cx }
        let t = (edgeY - remote.y) / dy
        return remote.x + t * (cx - remote.x)
    }

    /// The point on the outline of `node` that an edge touches on `side`, moved from
    /// the middle by `offset` but kept on the side.
    static func anchorPoint(node: NodeLayout, side: EdgeSide, offset: Float) -> LayoutPoint {
        let center = LayoutPoint(x: node.x + node.width / 2, y: node.y + node.height / 2)
        let maxOffset = (side.isVertical ? node.height : node.width) / 2 - 1
        let clamped = maxOffset > 0 ? clamp(offset, from: -maxOffset, to: maxOffset) : 0
        let origin = applyPortOffset(to: center, side: side, offset: clamped)
        let direction = portStubPoint(from: LayoutPoint(x: 0, y: 0), side: side, length: 1)

        if node.shape == .circle || node.shape == .doubleCircle {
            let hit = rayEllipseIntersection(
                origin: origin, direction: direction, center: center,
                radiusX: node.width / 2, radiusY: node.height / 2
            )
            if let hit { return hit }
        }
        if let polygon = shapePolygonPoints(node: node),
           let hit = rayPolygonIntersection(origin: origin, direction: direction, polygon: polygon) {
            return hit
        }
        let base: LayoutPoint
        switch side {
        case .left: base = LayoutPoint(x: node.x, y: center.y)
        case .right: base = LayoutPoint(x: node.x + node.width, y: center.y)
        case .top: base = LayoutPoint(x: center.x, y: node.y)
        case .bottom: base = LayoutPoint(x: center.x, y: node.y + node.height)
        }
        return applyPortOffset(to: base, side: side, offset: clamped)
    }

    /// The corners of the outline of `node`, or `nil` for an outline that is not a
    /// polygon.
    static func shapePolygonPoints(node: NodeLayout) -> [LayoutPoint]? {
        let x = node.x
        let y = node.y
        let w = node.width
        let h = node.height
        let corners: [(x: Float, y: Float)]
        switch node.shape {
        case .rectangle, .roundRect, .actorBox, .stadium, .subroutine, .text:
            corners = [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
        case .diamond:
            let cx = x + w / 2
            let cy = y + h / 2
            corners = [(cx, y), (x + w, cy), (cx, y + h), (x, cy)]
        case .hexagon:
            let x1 = x + w * 0.25
            let x2 = x + w * 0.75
            let middle = y + h / 2
            corners = [(x1, y), (x2, y), (x + w, middle), (x2, y + h), (x1, y + h), (x, middle)]
        case .parallelogram:
            let offset = w * 0.18
            corners = [(x + offset, y), (x + w, y), (x + w - offset, y + h), (x, y + h)]
        case .parallelogramAlt:
            let offset = w * 0.18
            corners = [(x, y), (x + w - offset, y), (x + w, y + h), (x + offset, y + h)]
        case .trapezoid:
            let offset = w * 0.18
            corners = [(x + offset, y), (x + w - offset, y), (x + w, y + h), (x, y + h)]
        case .trapezoidAlt:
            let offset = w * 0.18
            corners = [(x, y), (x + w, y), (x + w - offset, y + h), (x + offset, y + h)]
        case .asymmetric:
            let slant = w * 0.22
            corners = [(x, y), (x + w - slant, y), (x + w, y + h / 2), (x + w - slant, y + h), (x, y + h)]
        case .forkJoin, .cylinder, .circle, .doubleCircle, .mindmapDefault:
            return nil
        }
        return corners.map { LayoutPoint(x: $0.x, y: $0.y) }
    }

    /// The first point at which a ray leaves or enters `polygon`.
    static func rayPolygonIntersection(
        origin: LayoutPoint, direction: LayoutPoint, polygon: [LayoutPoint]
    ) -> LayoutPoint? {
        guard polygon.count >= 2 else { return nil }
        var nearest: Float?
        for side in PathSegments(polygon + [polygon[0]]) {
            let sx = side.end.x - side.start.x
            let sy = side.end.y - side.start.y
            let qx = side.start.x - origin.x
            let qy = side.start.y - origin.y
            let denominator = direction.x * sy - direction.y * sx
            if abs(denominator) < 1e-6 { continue }
            let t = (qx * sy - qy * sx) / denominator
            let u = (qx * direction.y - qy * direction.x) / denominator
            guard t >= 0, u >= 0, u <= 1 else { continue }
            if let current = nearest, t >= current { continue }
            nearest = t
        }
        return nearest.map { LayoutPoint(x: origin.x + direction.x * $0, y: origin.y + direction.y * $0) }
    }

    /// The first point at which a ray crosses an ellipse.
    static func rayEllipseIntersection(
        origin: LayoutPoint, direction: LayoutPoint, center: LayoutPoint, radiusX rx: Float, radiusY ry: Float
    ) -> LayoutPoint? {
        let dx = direction.x
        let dy = direction.y
        let ox = origin.x - center.x
        let oy = origin.y - center.y
        let a = (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry)
        let b = 2 * ((ox * dx) / (rx * rx) + (oy * dy) / (ry * ry))
        let c = (ox * ox) / (rx * rx) + (oy * oy) / (ry * ry) - 1
        let discriminant = b * b - 4 * a * c
        if discriminant < 0 || abs(a) < 1e-6 { return nil }
        let root = discriminant.squareRoot()
        let near = (-b - root) / (2 * a)
        let far = (-b + root) / (2 * a)
        let t: Float
        if near >= 0 {
            t = near
        } else if far >= 0 {
            t = far
        } else {
            return nil
        }
        return LayoutPoint(x: origin.x + dx * t, y: origin.y + dy * t)
    }
}
