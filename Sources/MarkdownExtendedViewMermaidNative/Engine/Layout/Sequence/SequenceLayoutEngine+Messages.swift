// SequenceLayoutEngine+Messages.swift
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

extension SequenceLayoutEngine {

    /// The x at which a message starts and ends.
    struct MessageEnds {
        var from: Float
        var to: Float
    }

    static func messageEnds(
        _ input: Input, nodes: SortedMap<String, NodeLayout>
    ) throws -> [MessageEnds] {
        try input.graph.edges.map { edge in
            guard let from = nodes[edge.from], let to = nodes[edge.to] else {
                throw MermaidError.internalFailure(
                    reason: "message from '\(edge.from)' to '\(edge.to)' has an end without a node"
                )
            }
            return MessageEnds(from: laneCenter(from), to: laneCenter(to))
        }
    }

    /// The messages as horizontal lines. One to its own sender is a loop to the right.
    static func routeMessages(
        _ input: Input, ends: [MessageEnds], rows: MessageRows, labels: MessageLabels
    ) throws -> [EdgeLayout] {
        let loop = input.metrics.noteGapX * 1.4
        var edges: [EdgeLayout] = []
        for (index, edge) in input.graph.edges.enumerated() {
            try Task.checkCancellation()
            let x = ends[index].from
            let y = rows.messageYs[index]
            let points = edge.from == edge.to
                ? [
                    LayoutPoint(x: x, y: y), LayoutPoint(x: x + loop, y: y),
                    LayoutPoint(x: x + loop, y: y + loop), LayoutPoint(x: x, y: y + loop),
                ]
                : [LayoutPoint(x: x, y: y), LayoutPoint(x: ends[index].to, y: y)]

            var style = NodeStyles.resolveEdgeStyle(index, graph: input.graph)
            if edge.style == .dotted, style.dasharray == nil { style.dasharray = "3 3" }
            edges.append(EdgeLayout(
                from: edge.from, to: edge.to, label: labels.center[index],
                startLabel: labels.start[index], endLabel: labels.end[index],
                points: points, directed: edge.directed, arrowStart: edge.arrowStart,
                arrowEnd: edge.arrowEnd, arrowStartKind: edge.arrowStartKind,
                arrowEndKind: edge.arrowEndKind, startDecoration: edge.startDecoration,
                endDecoration: edge.endDecoration, style: edge.style, overrideStyle: style
            ))
        }
        return edges
    }

    /// The numbers beside the start of every message, when the source asks for them.
    static func numberMessages(
        _ input: Input, ends: [MessageEnds], rows: MessageRows
    ) -> [SequenceNumberLayout] {
        guard var value = input.graph.sequenceAutonumber else { return [] }
        let rise = Float.maximum(input.theme.fontSize * 0.85, 10)
        return zip(ends, rows.messageYs).map { ends, y in
            // A source can start at `Int.max`. The numbers after it do not fit an `Int`:
            // they turn negative, and `UInt(bitPattern:)` gives the right ones.
            defer { value &+= 1 }
            return SequenceNumberLayout(
                x: ends.from + (ends.to >= ends.from ? 16 : -16), y: y - rise, value: value
            )
        }
    }
}
