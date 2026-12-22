// EdgeSide.swift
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
/// The side of a node at which an edge starts or ends.
enum EdgeSide: Equatable, Hashable, Sendable {
    case left
    case right
    case top
    case bottom

    /// Whether the side is a vertical line. An edge leaves such a side horizontally.
    var isVertical: Bool { self == .left || self == .right }

    /// The axis along which ports are spread on the side.
    var portAxis: PortAxis { isVertical ? .y : .x }
}

/// The axis along which the ports of a side are spread.
enum PortAxis: Equatable, Hashable, Sendable {
    case x
    case y
}

/// Where an edge touches its two nodes. An offset is measured along the side,
/// from its middle.
struct EdgePortInfo: Equatable, Sendable {
    var startSide: EdgeSide
    var endSide: EdgeSide
    var startOffset: Float
    var endOffset: Float
}

/// One end of an edge waiting for its place on a side.
struct PortCandidate: Equatable, Sendable {
    /// Index into `Graph.edges`.
    var edgeIndex: Int
    var isStart: Bool
    /// Where the edge would cross the side if it were straight.
    var otherPosition: Float
}

/// The sides chosen for an edge.
struct EdgeSideChoice: Equatable, Sendable {
    var start: EdgeSide
    var end: EdgeSide
    /// Whether the edge runs against its own axis, its target lying before its source.
    var isBackward: Bool

    /// Whether `other` uses the same two sides.
    func hasSameSides(as other: EdgeSideChoice) -> Bool {
        start == other.start && end == other.end
    }
}

/// How many edge ends each side of each node already has.
struct SideLoads: Equatable, Sendable {
    /// Counts of one node.
    private struct Counts: Equatable, Sendable {
        var left = 0
        var right = 0
        var top = 0
        var bottom = 0

        subscript(side: EdgeSide) -> Int {
            get {
                switch side {
                case .left: return left
                case .right: return right
                case .top: return top
                case .bottom: return bottom
                }
            }
            set {
                switch side {
                case .left: left = newValue
                case .right: right = newValue
                case .top: top = newValue
                case .bottom: bottom = newValue
                }
            }
        }
    }

    private var counts: [String: Counts] = [:]

    /// Edge ends on `side` of the node `nodeId`; 0 for a node not seen yet.
    func load(nodeId: String, side: EdgeSide) -> Int {
        counts[nodeId]?[side] ?? 0
    }

    /// Count one more edge end on `side` of the node `nodeId`.
    mutating func bump(nodeId: String, side: EdgeSide) {
        counts[nodeId, default: Counts()][side] += 1
    }
}
