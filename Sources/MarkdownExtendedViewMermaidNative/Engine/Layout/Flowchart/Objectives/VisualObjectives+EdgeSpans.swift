// VisualObjectives+EdgeSpans.swift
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

    /// An edge with a label, by the numbers of its nodes.
    private struct LabelledEdge {
        var from: Int
        var to: Int
        /// The space that the labels need between the two nodes.
        var requiredGap: Float
    }

    /// Move nodes forwards until each edge label fits between the nodes of its edge.
    ///
    /// The node that is further along the main axis moves, with its whole subgraph when
    /// the edge leads from one subgraph of a flowchart to another. A move can take space
    /// from another edge, so several passes are made.
    static func relaxEdgeSpanConstraints(
        graph: Graph, layoutEdges: [Edge], nodes: inout NodeBoxes, theme: Theme,
        config: LayoutConfig
    ) throws {
        switch graph.kind {
        case .class, .flowchart, .state, .er: break
        default: return
        }
        let horizontal = graph.direction.isHorizontal
        let edges = try labelledEdges(
            layoutEdges, kind: graph.kind, nodes: nodes, horizontal: horizontal, theme: theme,
            config: config
        )
        guard !edges.isEmpty else { return }
        let groups = try FlowchartGroups(graph: graph, nodes: nodes)
        let stepLimit = Float.maximum(
            config.rankSpacing + config.nodeSpacing, LayoutConstants.edgeRelaxStepMin
        )

        for _ in 0..<max(config.flowchart.objective.edgeRelaxPasses, 1) {
            try Task.checkCancellation()
            var changed = false
            for edge in edges {
                let from = nodes.boxes[edge.from].mainCenter(horizontal: horizontal)
                let to = nodes.boxes[edge.to].mainCenter(horizontal: horizontal)
                let isForward = to.center - from.center >= 0
                let gap = isForward
                    ? (to.center - to.half) - (from.center + from.half)
                    : (from.center - from.half) - (to.center + to.half)
                guard gap + LayoutConstants.edgeRelaxGapTolerance < edge.requiredGap else {
                    continue
                }
                let delta = Float.minimum(edge.requiredGap - gap, stepLimit)
                let (behind, ahead) = isForward ? (edge.from, edge.to) : (edge.to, edge.from)
                for number in groups?.nodesToMove(with: ahead, awayFrom: behind) ?? [ahead] {
                    nodes.boxes[number].shiftMain(by: delta, horizontal: horizontal)
                }
                changed = true
            }
            if !changed { break }
        }
    }

    /// The edges whose labels need room between two visible nodes.
    ///
    /// Dotted flowchart edges are left out: they mostly carry remarks, which are placed
    /// later without moving any node.
    private static func labelledEdges(
        _ edges: [Edge], kind: DiagramKind, nodes: NodeBoxes, horizontal: Bool, theme: Theme,
        config: LayoutConfig
    ) throws -> [LabelledEdge] {
        var result: [LabelledEdge] = []
        for edge in edges {
            try Task.checkCancellation()
            guard let from = nodes.number(of: edge.from), let to = nodes.number(of: edge.to),
                !nodes.boxes[from].isHidden, !nodes.boxes[to].isHidden,
                kind != .flowchart || edge.style != .dotted,
                let gap = requiredGap(
                    for: edge, horizontal: horizontal, theme: theme, config: config
                )
            else { continue }
            result.append(LabelledEdge(from: from, to: to, requiredGap: gap))
        }
        return result
    }

    /// The space that the labels of `edge` need, or `nil` when it has none.
    private static func requiredGap(
        for edge: Edge, horizontal: Bool, theme: Theme, config: LayoutConfig
    ) -> Float? {
        let label = visibleText(edge.label)
        let startLabel = visibleText(edge.startLabel)
        let endLabel = visibleText(edge.endLabel)
        if label == nil, startLabel == nil, endLabel == nil { return nil }

        func extent(of text: String) -> Float {
            let block = LayoutText.measureLabel(text, theme: theme, config: config)
            return horizontal ? block.width : block.height
        }
        let objective = config.flowchart.objective
        var gap = Float.maximum(config.nodeSpacing * objective.edgeGapFloorRatio, 8)
        if let label {
            gap += extent(of: label) * objective.edgeLabelWeight
            gap += theme.fontSize * LayoutConstants.edgeLabelPadScale
        }
        for label in [startLabel, endLabel] {
            guard let label else { continue }
            gap += extent(of: label) * objective.endpointLabelWeight
            gap += theme.fontSize * LayoutConstants.endpointLabelPadScale
        }
        if startLabel != nil, endLabel != nil {
            gap += theme.fontSize * LayoutConstants.dualEndpointExtraPadScale
        }
        let largest = (config.rankSpacing + config.nodeSpacing) * LayoutConstants.maxMainGapFactor
        return Float.minimum(gap, largest)
    }

    /// `text`, unless it is missing or consists of white space.
    private static func visibleText(_ text: String?) -> String? {
        guard let text, !text.unicodeScalars.allSatisfy(\.isSpace) else { return nil }
        return text
    }
}
