// VisualObjectives+Compaction.swift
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

extension VisualObjectives {

    /// A node on its row: its number, and where it begins and ends on the main axis.
    private struct BandEntry {
        var node: Int
        var start: Float
        var end: Float
    }

    /// Close the wide gaps in the rows of a large, dense flowchart that is much longer
    /// than it is wide.
    ///
    /// Nodes keep their order in a row and their position across it. Flowcharts with
    /// subgraphs are left as they are.
    static func compactLargeFlowchartWhitespace(
        graph: Graph, nodes: inout NodeBoxes, config: LayoutConfig
    ) throws {
        guard graph.kind == .flowchart, graph.subgraphs.isEmpty else { return }
        let visible = nodes.boxes.indices.filter {
            !nodes.boxes[$0].isHidden && !nodes.boxes[$0].isSubgraphAnchor
        }
        guard visible.count >= 16 else { return }
        let edgeCount = graph.edges.reduce(0) { count, edge in
            nodes.number(of: edge.from) != nil && nodes.number(of: edge.to) != nil
                ? count + 1 : count
        }
        guard edgeCount >= 24, Float(edgeCount) / Float(visible.count) >= 1.2 else { return }

        let horizontal = graph.direction.isHorizontal
        var main = SpanUnion()
        var cross = SpanUnion()
        for number in visible {
            main.add(nodes.boxes[number].mainSpan(horizontal: horizontal))
            cross.add(nodes.boxes[number].crossSpan(horizontal: horizontal))
        }
        if main.isEmpty || cross.isEmpty { return }
        let longest = Float.maximum(config.flowchart.objective.maxAspectRatio, 1)
        if main.length / cross.length <= longest { return }

        try Task.checkCancellation()
        let bandSize = Float.maximum(config.nodeSpacing * 1.25, 24)
        let desiredGap = Float.maximum(config.nodeSpacing * 0.72, 10)
        let bands = bands(of: visible, nodes: nodes, size: bandSize, horizontal: horizontal)
        for entries in bands.values where entries.count >= 2 {
            closeGaps(in: entries, nodes: &nodes, desiredGap: desiredGap, horizontal: horizontal)
        }
    }

    /// The nodes in rows of the given height, by the position of their centres.
    private static func bands(
        of numbers: [Int], nodes: NodeBoxes, size: Float, horizontal: Bool
    ) -> [Int32: [BandEntry]] {
        var bands: [Int32: [BandEntry]] = [:]
        for number in numbers {
            let rect = nodes.boxes[number].rect
            let center = horizontal ? rect.y + rect.height * 0.5 : rect.x + rect.width * 0.5
            let span = nodes.boxes[number].mainSpan(horizontal: horizontal)
            bands[saturated((center / size).rounded()), default: []].append(
                BandEntry(node: number, start: span.start, end: span.end)
            )
        }
        return bands
    }

    /// Move the nodes of one row back until no gap is wider than `desiredGap`.
    private static func closeGaps(
        in entries: [BandEntry], nodes: inout NodeBoxes, desiredGap: Float, horizontal: Bool
    ) {
        var shift: Float = 0
        var previousEnd: Float?
        for entry in LabelPlacement.sortedStably(entries, by: \.start) {
            if let previousEnd {
                let gap = entry.start - shift - previousEnd
                if gap > desiredGap { shift += gap - desiredGap }
            }
            if shift > 0 { nodes.boxes[entry.node].shiftMain(by: -shift, horizontal: horizontal) }
            previousEnd = entry.end - shift
        }
    }

    /// `value` without its fraction, held within the range of the integer type.
    /// NaN becomes 0.
    static func saturated<Integer: FixedWidthInteger>(_ value: Float) -> Integer {
        if value.isNaN { return 0 }
        return Integer(exactly: value.rounded(.towardZero)) ?? (value < 0 ? .min : .max)
    }
}
