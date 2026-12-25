// SequenceLayoutEngine+Bars.swift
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

/// The boxes around participants and the activation bars on lifelines.
extension SequenceLayoutEngine {

    /// The boxes that group participants, from the top of the picture to below the
    /// participants at the bottom. A box without a participant is left out.
    static func placeBoxes(
        _ input: Input, nodes: SortedMap<String, NodeLayout>, footboxes: [NodeLayout],
        lifelineEnd: Float
    ) throws -> [SequenceBoxLayout] {
        let padX = input.metrics.laneSidePadX
        let bottom = footboxes.reduce(lifelineEnd) { Float.maximum($0, $1.y + $1.height) }
        var boxes: [SequenceBoxLayout] = []
        for box in input.graph.sequenceBoxes {
            try Task.checkCancellation()
            let centers = box.participants.compactMap { nodes[$0].map(laneCenter) }
            let minX = centers.reduce(.infinity, Float.minimum)
            let maxX = centers.reduce(-.infinity, Float.maximum)
            guard minX.isFinite, maxX.isFinite else { continue }
            boxes.append(SequenceBoxLayout(
                x: minX - padX, y: 0, width: (maxX - minX) + padX * 2,
                height: bottom + input.theme.fontSize * 0.6,
                label: box.label.map(input.measure), color: box.color
            ))
        }
        return boxes
    }

    /// The bars on the lifelines of active participants.
    ///
    /// Bars that the source ends come in the order in which they end. Those that it
    /// leaves open follow and reach past the last message. The Rust renderer has these in
    /// a random order; here they are in the order of the participants' ids.
    static func placeActivations(
        _ input: Input, nodes: SortedMap<String, NodeLayout>, rows: MessageRows,
        lifelineStart: Float
    ) throws -> [SequenceActivationLayout] {
        let spacing = input.metrics.baseSpacing
        let end = (rows.messageYs.last ?? lifelineStart + spacing * 0.5) + spacing * 0.6
        let builder = ActivationBars(
            nodes: nodes, top: lifelineStart, minHeight: spacing * 0.6,
            width: Float.maximum(input.theme.fontSize * 0.625, 10)
        )
        let events = input.graph.sequenceActivations.enumerated().sorted { a, b in
            a.element.index == b.element.index
                ? a.offset < b.offset : a.element.index < b.element.index
        }

        var bars: [SequenceActivationLayout?] = []
        /// Where the open bars of each participant start, outermost first.
        var open: [String: [Float]] = [:]
        for (_, event) in events {
            try Task.checkCancellation()
            let y = rows.messageY(event.index) ?? end
            switch event.kind {
            case .activate:
                open[event.participant, default: []].append(y)
            case .deactivate:
                guard let start = open[event.participant]?.popLast() else { continue }
                let depth = open[event.participant]?.count ?? 0
                bars.append(builder.bar(event.participant, depth: depth, from: start, to: y))
            }
        }
        for participant in open.keys.sorted(by: String.isOrderedBefore) {
            for (depth, start) in (open[participant] ?? []).enumerated() {
                try Task.checkCancellation()
                bars.append(builder.bar(participant, depth: depth, from: start, to: end))
            }
        }
        return bars.compactMap { $0 }
    }

    private struct ActivationBars {
        let nodes: SortedMap<String, NodeLayout>
        let top: Float
        let minHeight: Float
        let width: Float

        /// The bar between two messages, moved to the right for each bar around it.
        func bar(
            _ participant: String, depth: Int, from start: Float, to end: Float
        ) -> SequenceActivationLayout? {
            guard let node = nodes[participant] else { return nil }
            let offset = Float.maximum(width * 0.6, 4)
            let height = abs(end - start)
            let y = Float.minimum(start, end)
            return SequenceActivationLayout(
                x: laneCenter(node) - width / 2 + Float(depth) * offset,
                y: y < top ? top : y, width: width,
                height: height < minHeight ? minHeight : height,
                participant: participant, depth: depth
            )
        }
    }
}
