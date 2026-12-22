// Routing.swift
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
/// The edge router: it finds a path for one edge at a time, around the nodes and
/// labels, and away from the edges drawn before it.
///
/// `routeEdgeWithAvoidance` is the entry point. The other functions are the
/// geometry it is built from, which port assignment and label placement also use.
/// Extensions in this folder hold them by subject.
enum Routing {
    /// Ratio of the node spacing used to pad self loops and to space candidate paths.
    static let routingPadRatio: Float = 0.6

    /// One straight piece of a routed path.
    struct Segment: Equatable, Sendable {
        var start: LayoutPoint
        var end: LayoutPoint
    }

    /// The straight pieces of a path, in order. A path of fewer than two points
    /// has none.
    struct PathSegments: Sequence, IteratorProtocol {
        private let points: [LayoutPoint]
        private var nextEnd = 1

        init(_ points: [LayoutPoint]) {
            self.points = points
        }

        mutating func next() -> Segment? {
            guard nextEnd < points.count else { return nil }
            defer { nextEnd += 1 }
            return Segment(start: points[nextEnd - 1], end: points[nextEnd])
        }
    }

    /// The whole part of `value`, limited to the range of `Int32`; 0 when `value`
    /// is not a number.
    ///
    /// `Int(_:)` stops the program on such values. A spacing setting can be large
    /// enough to produce them.
    static func wholeNumber(_ value: Float) -> Int {
        if value.isNaN { return 0 }
        if value >= 0x1p31 { return Int(Int32.max) }
        if value <= -0x1p31 { return Int(Int32.min) }
        return Int(value)
    }

    /// `value`, limited to a range. Unlike a pair of `minimum` and `maximum`, it
    /// passes a value that is not a number through.
    static func clamp(_ value: Float, from low: Float, to high: Float) -> Float {
        if value < low { return low }
        return value > high ? high : value
    }

    /// Whether ranks advance along the x axis.
    static func isHorizontal(_ direction: Direction) -> Bool {
        direction == .leftRight || direction == .rightLeft
    }
}
