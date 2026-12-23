// GeneratedLayouts.swift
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

@testable import MarkdownExtendedViewMermaidNative

/// Random numbers that are the same in every run (xorshift).
struct RepeatableNumbers {
    private var state: UInt64

    init(seed: Int) {
        state = (UInt64(seed + 77_000) &* 0x9E37_79B9_7F4A_7C15) | 1
    }

    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }

    mutating func below(_ count: Int) -> Int { Int((next() >> 11) % UInt64(count)) }

    mutating func chance(_ percent: Int) -> Bool { below(100) < percent }

    mutating func pick<Item>(_ items: [Item]) -> Item { items[below(items.count)] }

    /// A multiple of `unit` from `low` to `high`, sometimes a little more.
    mutating func number(_ low: Float, _ high: Float, unit: Float) -> Float {
        let value = low + Float(below(Int((high - low) / unit) + 1)) * unit
        return chance(25) ? value + Float(below(1000)) * 0.00137 : value
    }
}

/// A chart with paths that no router would make: mostly along the axes, but with
/// coincident points, tiny and slanted segments, paths on top of each other, huge
/// coordinates and coordinates that are not numbers.
struct GeneratedLayout {
    var graph = Graph()
    var config = LayoutConfig()
    var nodes = SortedMap<String, NodeLayout>()
    var paths: [[LayoutPoint]] = []

    enum Size {
        /// Up to 10 edges.
        case small
        /// Up to 45 edges, and now and then 90 between 40 nodes. Too slow for many seeds
        /// in a test without optimization.
        case large
    }

    /// How the coordinates of one layout are chosen.
    private struct Coordinates {
        var scale: Float
        var unit: Float
        var extent: Float
        /// Percentage of slanted segments.
        var slanted: Int
        var hasIrregularNumbers: Bool
    }

    init(seed: Int, size: Size = .small) {
        var numbers = RepeatableNumbers(seed: seed)
        graph.kind = numbers.pick([.flowchart, .er, .state, .class])
        let isDense = size == .large && seed % 40 == 39
        let coordinates = Coordinates(
            scale: isDense ? 1 : numbers.pick([1, 1, 1, 1, 1, 1, 0.01, 2000, 1e9, 3e17]),
            unit: isDense ? 10 : numbers.pick([20, 20, 10, 2.5, 1, 0.3]),
            extent: numbers.pick([100, 300, 900]),
            slanted: numbers.pick([0, 0, 5, 30, 100]),
            hasIrregularNumbers: !isDense && numbers.chance(10)
        )
        config.nodeSpacing = numbers.pick([50, 30, 12, 0, 1000, 1_000_000])
            * Float.maximum(coordinates.scale, 1)

        let nodeCount = isDense ? 40 : numbers.pick(size == .large ? [0, 1, 4, 12, 30] : [0, 1, 4, 8, 12])
        // One of the names does not belong to any node.
        let names = (0...nodeCount).map { "n\($0)" }
        for name in names.dropLast() {
            nodes[name] = Self.node(name, coordinates, &numbers)
        }
        let edgeCount = isDense
            ? 90 : numbers.pick(size == .large ? [1, 2, 5, 12, 30, 45] : [1, 2, 4, 6, 8, 10])
        for _ in 0..<edgeCount {
            graph.edges.append(
                RoutingRecordings.edge(from: numbers.pick(names), to: numbers.pick(names))
            )
            if let last = paths.last, numbers.chance(8) {
                paths.append(numbers.chance(50) ? last : last.reversed())
            } else {
                paths.append(Self.path(coordinates, &numbers))
            }
        }
        // There can be fewer paths than edges.
        if numbers.chance(10) { paths.removeLast() }
    }

    private static func node(
        _ name: String, _ coordinates: Coordinates, _ numbers: inout RepeatableNumbers
    ) -> NodeLayout {
        let (scale, unit, extent) = (coordinates.scale, coordinates.unit, coordinates.extent)
        let rect = LayoutRect(
            x: numbers.number(0, extent, unit: unit) * scale,
            y: numbers.number(0, extent, unit: unit) * scale,
            width: numbers.number(0, 60, unit: unit) * scale,
            height: numbers.number(0, 40, unit: unit) * scale
        )
        return RoutingRecordings.node(
            name, rect, hidden: numbers.chance(10), anchorSubgraph: numbers.chance(5) ? 0 : nil
        )
    }

    private static func path(
        _ coordinates: Coordinates, _ numbers: inout RepeatableNumbers
    ) -> [LayoutPoint] {
        let (scale, unit, extent) = (coordinates.scale, coordinates.unit, coordinates.extent)
        var points: [LayoutPoint] = []
        var point = LayoutPoint(
            x: numbers.number(0, extent, unit: unit) * scale,
            y: numbers.number(0, extent, unit: unit) * scale
        )
        var isVertical = numbers.chance(50)
        for _ in 0..<numbers.pick([0, 1, 2, 2, 3, 4, 5, 6, 6, 6, 8, 12, 20]) {
            points.append(point)
            let lengths = [
                numbers.number(-120, 120, unit: unit), numbers.number(-extent, extent, unit: unit),
                0, 0.0003, 2e-5,
            ]
            let length = numbers.pick(lengths) * scale
            if numbers.chance(coordinates.slanted) {
                point.x += length
                point.y += numbers.number(-100, 100, unit: unit) * scale
            } else if isVertical {
                point.y += length
            } else {
                point.x += length
            }
            if numbers.chance(85) { isVertical.toggle() }
            if coordinates.hasIrregularNumbers && numbers.chance(3) {
                point.x = numbers.pick([.infinity, .nan, -1e38, 1e30, 1e6])
            }
        }
        return points
    }
}

/// A number that stands for a list of points: equal for equal bits, and different for
/// other points with near certainty (FNV-1a). All values that are not numbers count as
/// one, because their bits depend on the processor.
struct PointDigest {
    private(set) var value: UInt64 = 0xCBF2_9CE4_8422_2325

    mutating func add(_ point: LayoutPoint?) {
        guard let point else { return add(bits: 7) }
        add(bits: point.x.isNaN ? 1 : point.x.bitPattern)
        add(bits: point.y.isNaN ? 1 : point.y.bitPattern)
    }

    mutating func add(_ paths: [[LayoutPoint]]) {
        for path in paths {
            add(bits: UInt32(path.count))
            for point in path { add(point) }
        }
    }

    private mutating func add(bits: UInt32) {
        value = (value ^ UInt64(bits)) &* 0x0000_0100_0000_01B3
    }
}
