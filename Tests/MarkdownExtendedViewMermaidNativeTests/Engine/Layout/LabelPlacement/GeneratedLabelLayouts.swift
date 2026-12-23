// GeneratedLabelLayouts.swift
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

extension GeneratedLayout {
    /// The layout with labels of all sizes on its paths, some of which have a place
    /// already, and the font size.
    func withLabels(seed: Int) -> (layout: Layout, fontSize: Float) {
        var numbers = RepeatableNumbers(seed: seed + 31_337)
        var layout = Layout(
            kind: numbers.pick([.flowchart, .flowchart, .flowchart, .class, .state, .er]),
            nodes: nodes, edges: [], subgraphs: [], width: numbers.pick([900, 300, 2000, 0]),
            height: numbers.pick([900, 300, 1200]), diagram: .graph(stateNotes: [])
        )
        layout.nodes.updateValues { _, node in
            node.label = .sized(node.width * 0.6, node.height * 0.5)
        }
        let longest: Float = numbers.pick([40, 90, 260])
        let share = numbers.pick([20, 60, 100])
        for (edge, points) in zip(graph.edges, paths) {
            func label(_ percent: Int) -> TextBlock? {
                guard numbers.chance(percent) else { return nil }
                return .sized(
                    numbers.number(0, longest, unit: 7.3), numbers.pick([16.8, 33.6, 0, 60])
                )
            }
            var placed = EdgeLayout.plain(
                from: edge.from, to: edge.to, points: points, label: label(share),
                startLabel: label(share / 4), endLabel: label(share / 4)
            )
            if !points.isEmpty && numbers.chance(40) {
                let point = numbers.pick(points)
                placed.labelAnchor = LayoutPoint(
                    point.x + numbers.number(-30, 30, unit: 1),
                    point.y + numbers.number(-30, 30, unit: 1)
                )
            }
            layout.edges.append(placed)
        }
        for _ in 0..<numbers.pick([0, 0, 1, 3]) {
            layout.subgraphs.append(Self.subgraph(&numbers))
        }
        return (layout, numbers.pick([13, 14, 16, 0, 40]))
    }

    private static func subgraph(_ numbers: inout RepeatableNumbers) -> SubgraphLayout {
        SubgraphLayout(
            label: numbers.chance(20) ? "  " : "Title",
            labelBlock: .sized(numbers.number(0, 90, unit: 5), 16.8), nodes: [],
            x: numbers.number(-20, 400, unit: 10), y: numbers.number(-20, 400, unit: 10),
            width: numbers.number(50, 500, unit: 10), height: numbers.number(50, 500, unit: 10),
            style: NodeStyle()
        )
    }
}
