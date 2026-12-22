// NodeBoxes.swift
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

/// The part of a node that the visual objectives read and move.
struct NodeBox {
    let id: String
    var rect: LayoutRect
    /// Whether the node only takes part in the layout and is not drawn.
    let isHidden: Bool
    /// Whether the node stands for a subgraph.
    let isSubgraphAnchor: Bool

    /// Where the box begins and ends along the axis on which ranks advance.
    func mainSpan(horizontal: Bool) -> (start: Float, end: Float) {
        horizontal ? (rect.x, rect.x + rect.width) : (rect.y, rect.y + rect.height)
    }

    /// Where the box begins and ends across the direction of the ranks.
    func crossSpan(horizontal: Bool) -> (start: Float, end: Float) {
        mainSpan(horizontal: !horizontal)
    }

    /// Centre along the axis on which ranks advance, and the distance from there to
    /// either end.
    func mainCenter(horizontal: Bool) -> (center: Float, half: Float) {
        horizontal
            ? (rect.x + rect.width / 2, rect.width / 2)
            : (rect.y + rect.height / 2, rect.height / 2)
    }

    mutating func shiftMain(by delta: Float, horizontal: Bool) {
        if horizontal {
            rect.x += delta
        } else {
            rect.y += delta
        }
    }

    mutating func shiftCross(by delta: Float, horizontal: Bool) {
        shiftMain(by: delta, horizontal: !horizontal)
    }
}

/// The boxes of all nodes of a layout, numbered in the order of their ids.
///
/// The passes below compare every pair of nodes and move whole groups again and
/// again. A number finds its box without hashing the id.
struct NodeBoxes {
    var boxes: [NodeBox]
    private let numbers: [String: Int]

    init(_ nodes: SortedMap<String, NodeLayout>) {
        var boxes: [NodeBox] = []
        var numbers: [String: Int] = [:]
        boxes.reserveCapacity(nodes.count)
        numbers.reserveCapacity(nodes.count)
        for (id, node) in nodes {
            numbers[id] = boxes.count
            boxes.append(
                NodeBox(
                    id: id,
                    rect: LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height),
                    isHidden: node.hidden, isSubgraphAnchor: node.anchorSubgraph != nil
                )
            )
        }
        self.boxes = boxes
        self.numbers = numbers
    }

    /// The number of the node `id`, or `nil` when the layout does not have it.
    func number(of id: String) -> Int? {
        numbers[id]
    }

    /// Give the nodes that these boxes were made from their new positions.
    func move(_ nodes: inout SortedMap<String, NodeLayout>) {
        var number = 0
        nodes.updateValues { _, node in
            node.x = boxes[number].rect.x
            node.y = boxes[number].rect.y
            number += 1
        }
    }
}
