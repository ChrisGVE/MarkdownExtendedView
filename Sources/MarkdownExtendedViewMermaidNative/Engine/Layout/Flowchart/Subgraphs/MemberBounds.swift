// MemberBounds.swift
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
/// The area that a group of placed nodes covers.
///
/// The main axis is the one along which the ranks of the diagram advance. The cross
/// axis is the other one.
struct MemberBounds: Equatable {
    var minX = Float.greatestFiniteMagnitude
    var minY = Float.greatestFiniteMagnitude
    var maxX = -Float.greatestFiniteMagnitude
    var maxY = -Float.greatestFiniteMagnitude

    var width: Float { maxX - minX }
    var height: Float { maxY - minY }

    init() {}

    /// The area of the nodes of `ids` that exist, or `nil` when none does.
    init?(of ids: some Sequence<String>, in nodes: SortedMap<String, NodeLayout>) {
        for id in ids {
            if let node = nodes[id] { include(node) }
        }
        if isEmpty { return nil }
    }

    /// Whether no node was included.
    var isEmpty: Bool { minX == .greatestFiniteMagnitude }

    mutating func include(_ node: NodeLayout) {
        minX = Float.minimum(minX, node.x)
        minY = Float.minimum(minY, node.y)
        maxX = Float.maximum(maxX, node.x + node.width)
        maxY = Float.maximum(maxY, node.y + node.height)
    }

    /// The area with the padding of a subgraph around it.
    func padded(by padding: SubgraphPadding) -> MemberBounds {
        var padded = self
        padded.minX = minX - padding.x
        padded.minY = minY - padding.top
        padded.maxX = maxX + padding.x
        padded.maxY = maxY + padding.bottom
        return padded
    }

    // MARK: Axes

    /// The smallest and the largest coordinate on one axis.
    func span(alongX: Bool) -> (min: Float, max: Float) {
        alongX ? (minX, maxX) : (minY, maxY)
    }

    /// The size on one axis.
    func extent(alongX: Bool) -> Float {
        alongX ? width : height
    }

    mutating func move(by offset: Float, alongX: Bool) {
        if alongX {
            minX += offset
            maxX += offset
        } else {
            minY += offset
            maxY += offset
        }
    }
}

extension MemberBounds {
    /// The order of two places on an axis. Equal ones, and those that cannot be
    /// compared, keep the order of their `position`.
    static func isBefore(
        _ left: (start: Float, position: Int), _ right: (start: Float, position: Int)
    ) -> Bool {
        if left.start < right.start { return true }
        if left.start > right.start { return false }
        return left.position < right.position
    }
}

extension SortedMap where Key == String, Value == NodeLayout {
    /// Move the nodes of `ids` that exist. An id listed twice moves twice.
    mutating func move(_ ids: some Sequence<String>, by offset: Float, alongX: Bool) {
        for id in ids {
            guard var node = self[id] else { continue }
            if alongX { node.x += offset } else { node.y += offset }
            self[id] = node
        }
    }
}
