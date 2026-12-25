// SequenceLayoutEngine+Bounds.swift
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

/// Measures how far a sequence diagram reaches, and moves it to the origin.
extension SequenceLayoutEngine {

    /// Give `layout` the size of its content, and move the content to the top left corner.
    static func finalizeSequenceLayoutBounds(_ layout: inout Layout) {
        guard case var .sequence(data) = layout.diagram else { return }
        var extent = Extent()
        extent.include(data)
        for (_, node) in layout.nodes { extent.include(node) }
        for edge in layout.edges { extent.include(edge) }

        guard extent.minX.isFinite, extent.minY.isFinite, extent.maxX.isFinite,
            extent.maxY.isFinite
        else {
            layout.width = 1
            layout.height = 1
            return
        }
        let dx = 0 - extent.minX
        let dy = 0 - extent.minY
        if abs(dx) > 1e-3 || abs(dy) > 1e-3 {
            data.move(x: dx, y: dy)
            layout.diagram = .sequence(data)
            layout.nodes.updateValues { _, node in
                node.x += dx
                node.y += dy
            }
            for index in layout.edges.indices { layout.edges[index].move(x: dx, y: dy) }
            extent.move(x: dx, y: dy)
        }
        layout.width = Float.maximum(extent.maxX - extent.minX, 1)
        layout.height = Float.maximum(extent.maxY - extent.minY, 1)
    }

    /// The smallest area around everything included so far.
    private struct Extent {
        private(set) var minX = Float.infinity
        private(set) var minY = Float.infinity
        private(set) var maxX = -Float.infinity
        private(set) var maxY = -Float.infinity

        mutating func include(_ x: Float, _ y: Float, _ width: Float = 0, _ height: Float = 0) {
            minX = Float.minimum(minX, x)
            minY = Float.minimum(minY, y)
            maxX = Float.maximum(maxX, x + width)
            maxY = Float.maximum(maxY, y + height)
        }

        mutating func include(_ node: NodeLayout) {
            include(node.x, node.y, node.width, node.height)
        }

        /// Everything but the lifelines, which lie between the participant boxes.
        mutating func include(_ data: SequenceData) {
            for node in data.footboxes { include(node) }
            for box in data.boxes { include(box.x, box.y, box.width, box.height) }
            for frame in data.frames { include(frame.x, frame.y, frame.width, frame.height) }
            for note in data.notes { include(note.x, note.y, note.width, note.height) }
            for bar in data.activations { include(bar.x, bar.y, bar.width, bar.height) }
            for number in data.numbers { include(number.x, number.y) }
        }

        mutating func include(_ edge: EdgeLayout) {
            for point in edge.points { include(point.x, point.y) }
            include(edge.label, at: edge.labelAnchor, .center)
            include(edge.startLabel, at: edge.startLabelAnchor, .endpoint)
            include(edge.endLabel, at: edge.endLabelAnchor, .endpoint)
        }

        private mutating func include(
            _ label: TextBlock?, at anchor: LayoutPoint?, _ place: SequenceLabelPlace
        ) {
            guard let label, let anchor else { return }
            let area = place.area(of: label, at: anchor)
            include(area.x, area.y, area.width, area.height)
        }

        mutating func move(x: Float, y: Float) {
            minX += x
            minY += y
            maxX += x
            maxY += y
        }
    }
}

// MARK: - Moving

private extension EdgeLayout {
    mutating func move(x: Float, y: Float) {
        for index in points.indices {
            points[index].x += x
            points[index].y += y
        }
        for anchor in [\EdgeLayout.labelAnchor, \.startLabelAnchor, \.endLabelAnchor] {
            self[keyPath: anchor]?.x += x
            self[keyPath: anchor]?.y += y
        }
    }
}

private extension SequenceData {
    mutating func move(x: Float, y: Float) {
        for index in lifelines.indices {
            lifelines[index].x += x
            lifelines[index].y1 += y
            lifelines[index].y2 += y
        }
        Self.move(&footboxes, \.x, \.y, by: (x, y))
        Self.move(&boxes, \.x, \.y, by: (x, y))
        Self.move(&notes, \.x, \.y, by: (x, y))
        Self.move(&activations, \.x, \.y, by: (x, y))
        Self.move(&numbers, \.x, \.y, by: (x, y))
        Self.move(&frames, \.x, \.y, by: (x, y))
        Self.move(&frames, \.labelBox.x, \.labelBox.y, by: (x, y))
        Self.move(&frames, \.label.x, \.label.y, by: (x, y))
        for index in frames.indices {
            Self.move(&frames[index].sectionLabels, \.x, \.y, by: (x, y))
            for divider in frames[index].dividers.indices {
                frames[index].dividers[divider] += y
            }
        }
    }

    private static func move<Item>(
        _ items: inout [Item], _ x: WritableKeyPath<Item, Float>,
        _ y: WritableKeyPath<Item, Float>, by distance: (x: Float, y: Float)
    ) {
        for index in items.indices {
            items[index][keyPath: x] += distance.x
            items[index][keyPath: y] += distance.y
        }
    }
}
