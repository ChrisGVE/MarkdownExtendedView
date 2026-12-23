// PathCleanup+NodeBoxes.swift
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
    /// The boxes of the visible nodes, read once from the layout for a whole pass.
    ///
    /// A segment is only compared with the boxes near it.
    struct NodeBoxes {
        private let boxes: RectIndex
        /// For each box, the number of its node id.
        private let owners: [Int]
        private let numbers: [String: Int]

        init(_ nodes: SortedMap<String, NodeLayout>) {
            var boxes: [LayoutRect] = []
            var owners: [Int] = []
            var numbers: [String: Int] = [:]
            for (_, node) in nodes where !node.hidden && node.anchorSubgraph == nil {
                let number = numbers[node.id] ?? numbers.count
                numbers[node.id] = number
                boxes.append(Routing.box(of: node))
                owners.append(number)
            }
            self.boxes = RectIndex(boxes)
            self.owners = owners
            self.numbers = numbers
        }

        /// The boxes of all nodes but the two given.
        func others(fromId: String, toId: String) -> Obstacles {
            Obstacles(boxes: self, from: numbers[fromId], to: numbers[toId])
        }

        /// The smallest rectangle around all nodes, moved outwards by `pad`.
        func perimeter(pad: Float) -> Perimeter {
            var result = Perimeter(
                left: .greatestFiniteMagnitude, right: -.greatestFiniteMagnitude,
                top: .greatestFiniteMagnitude, bottom: -.greatestFiniteMagnitude
            )
            for box in boxes.rects {
                result.left = Float.minimum(result.left, box.x)
                result.right = Float.maximum(result.right, box.x + box.width)
                result.top = Float.minimum(result.top, box.y)
                result.bottom = Float.maximum(result.bottom, box.y + box.height)
            }
            result.left -= pad
            result.right += pad
            result.top -= pad
            result.bottom += pad
            return result
        }

        /// Call `body` with each box that `segment` touches and that belongs to neither of
        /// the two nodes, in node order, until it returns `false`.
        @inline(__always)
        fileprivate func visit(
            touchedBy segment: Routing.Segment, exceptOf from: Int?, _ to: Int?, _ body: (LayoutRect) -> Bool
        ) {
            boxes.visit(near: Area(around: segment)) { index in
                let box = boxes.rects[index]
                guard Routing.segmentIntersectsRect(from: segment.start, to: segment.end, box),
                      owners[index] != from, owners[index] != to
                else { return true }
                return body(box)
            }
        }
    }

    /// The boxes that a path between two nodes must not run into.
    struct Obstacles {
        fileprivate let boxes: NodeBoxes
        /// The numbers of the two nodes; `nil` for a node without a visible box.
        fileprivate let from: Int?
        fileprivate let to: Int?

        func areHit(by path: [LayoutPoint]) -> Bool {
            Routing.PathSegments(path).contains { areHit(by: $0) }
        }

        func areHit(by segment: Routing.Segment) -> Bool {
            var isHit = false
            boxes.visit(touchedBy: segment, exceptOf: from, to) { _ in
                isHit = true
                return false
            }
            return isHit
        }

        /// The same, with the answers `known` for the segments of a similar path.
        func areHit(by path: [LayoutPoint], known: SegmentNotes<Bool>) -> Bool {
            Routing.PathSegments(path).enumerated().contains { index, segment in
                known.note(ofSegment: index, in: path) ?? areHit(by: segment)
            }
        }

        /// The boxes that `segment` runs into, in node order.
        func hit(by segment: Routing.Segment) -> [LayoutRect] {
            var hit: [LayoutRect] = []
            boxes.visit(touchedBy: segment, exceptOf: from, to) { box in
                hit.append(box)
                return true
            }
            return hit
        }
    }
}
