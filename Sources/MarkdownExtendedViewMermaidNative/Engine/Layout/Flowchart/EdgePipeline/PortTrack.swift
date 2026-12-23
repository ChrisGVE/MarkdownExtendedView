// PortTrack.swift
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

/// A line on which the ports of a node are spread, so that no two coincide.
enum PortTrack: Equatable, Hashable, Sendable {
    /// One side of the node.
    case side(EdgeSide)
    /// Two opposite sides together, which keeps their edges from facing each other.
    case axis(PortAxis)

    /// The track for an edge end on `side` of `node`.
    ///
    /// - Parameters:
    ///   - degree: Number of edge ends at the node.
    ///   - sideCount: Number of edge ends on `side`.
    ///   - oppositeCount: Number of edge ends on the side across.
    static func portTrack(
        node: NodeLayout, side: EdgeSide, degree: Int, sideCount: Int, oppositeCount: Int
    ) -> PortTrack {
        let isAxisWide = usesAxisWideTrack(
            node: node, degree: degree, sideCount: sideCount, oppositeCount: oppositeCount
        )
        return isAxisWide ? .axis(side.portAxis) : .side(side)
    }

    /// Whether a side shares its track with the side across: together they have at
    /// least three edge ends, two of them on one side.
    ///
    /// The shape never decides: of three edge ends, two are always on one side. The
    /// Rust renderer has the same rule.
    static func usesAxisWideTrack(
        node: NodeLayout, degree: Int, sideCount: Int, oppositeCount: Int
    ) -> Bool {
        let axisTotal = sideCount + oppositeCount
        guard degree > 2, axisTotal > 2 else { return false }
        return sideCount > 1 || oppositeCount > 1 || (isBranchingPortShape(node) && axisTotal >= 3)
    }

    /// Whether the outline of `node` has sloping sides.
    private static func isBranchingPortShape(_ node: NodeLayout) -> Bool {
        switch node.shape {
        case .diamond, .hexagon, .parallelogram, .parallelogramAlt, .trapezoid, .trapezoidAlt, .asymmetric:
            return true
        default:
            return false
        }
    }

    private var axis: PortAxis {
        switch self {
        case .side(let side): return side.portAxis
        case .axis(let axis): return axis
        }
    }

    /// Length of the track on `node`.
    func length(on node: NodeLayout) -> Float {
        axis == .x ? node.width : node.height
    }

    /// Coordinate at which the track starts on `node`.
    func start(on node: NodeLayout) -> Float {
        axis == .x ? node.x : node.y
    }
}
