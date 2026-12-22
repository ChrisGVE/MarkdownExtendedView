// VisualObjectives+Wrapping.swift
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

    /// Place the subgraphs of a large flowchart in several rows when together they are
    /// much longer than wide.
    static func rebalanceTopLevelSubgraphsAspect(
        graph: Graph, nodes: inout NodeBoxes, config: LayoutConfig
    ) throws {
        guard graph.kind == .flowchart, graph.subgraphs.count >= 2, graph.nodes.count >= 120
        else { return }
        let horizontal = graph.direction.isHorizontal
        var groups = try VisualGroup.topLevelGroups(
            graph: graph, nodes: nodes, horizontal: horizontal
        )
        let objective = config.flowchart.objective
        guard groups.count >= objective.wrapMinGroups else { return }

        var main = SpanUnion()
        var cross = SpanUnion()
        for group in groups {
            main.add((group.main.min, group.main.max))
            cross.add((group.cross.min, group.cross.max))
        }
        if main.isEmpty || cross.isEmpty { return }
        let targetAspect = Float.maximum(objective.maxAspectRatio, 1)
        let aspect = main.length / cross.length
        if aspect <= targetAspect { return }

        let ratio = isChainLike(graph: graph, groups: groups)
            ? aspect / targetAspect : (aspect / targetAspect).squareRoot()
        let rowCount = min(max(saturated(ratio.rounded(.up)), 2), groups.count)
        try arrange(
            &groups, inRows: rowCount, from: (main: main.min, cross: cross.min),
            gap: (
                main: Float.maximum(config.nodeSpacing, 12)
                    * Float.maximum(objective.wrapMainGapScale, 0.1),
                cross: Float.maximum(config.rankSpacing, 12)
                    * Float.maximum(objective.wrapCrossGapScale, 0.1)
            ),
            nodes: &nodes, horizontal: horizontal
        )
    }

    /// Place `groups` one after the other in rows of nearly the same number of groups.
    private static func arrange(
        _ groups: inout [VisualGroup], inRows rowCount: Int,
        from origin: (main: Float, cross: Float), gap: (main: Float, cross: Float),
        nodes: inout NodeBoxes, horizontal: Bool
    ) throws {
        let (groupsPerRow, longerRows) = groups.count.quotientAndRemainder(dividingBy: rowCount)
        var rowStart = 0
        var cursorCross = origin.cross
        for row in 0..<rowCount {
            try Task.checkCancellation()
            let rowEnd = rowStart + groupsPerRow + (row < longerRows ? 1 : 0)
            var cursorMain = origin.main
            var rowSpan: Float = 0
            for index in rowStart..<rowEnd {
                let deltaMain = cursorMain - groups[index].main.min
                let deltaCross = cursorCross - groups[index].cross.min
                for number in groups[index].nodes {
                    nodes.boxes[number].shiftMain(by: deltaMain, horizontal: horizontal)
                    nodes.boxes[number].shiftCross(by: deltaCross, horizontal: horizontal)
                }
                groups[index].main.shift(by: deltaMain)
                groups[index].cross.shift(by: deltaCross)
                cursorMain = groups[index].main.max + gap.main
                rowSpan = Float.maximum(
                    rowSpan, groups[index].cross.max - groups[index].cross.min
                )
            }
            cursorCross += rowSpan + gap.cross
            rowStart = rowEnd
        }
    }

    /// Whether the edges between the groups lead from one to the next, without a group
    /// that has several predecessors or successors.
    private static func isChainLike(graph: Graph, groups: [VisualGroup]) -> Bool {
        guard groups.count >= 3 else { return false }
        var groupOfNode: [String: Int] = [:]
        for (index, group) in groups.enumerated() {
            for id in group.nodeIds { groupOfNode[id] = index }
        }
        var incoming = [Int](repeating: 0, count: groups.count)
        var outgoing = incoming
        var crossEdges = 0
        for edge in graph.edges {
            guard let from = groupOfNode[edge.from], let to = groupOfNode[edge.to], from != to
            else { continue }
            crossEdges += 1
            outgoing[from] += 1
            incoming[to] += 1
        }
        return crossEdges >= groups.count - 1
            && incoming.allSatisfy { $0 <= 1 } && outgoing.allSatisfy { $0 <= 1 }
    }
}
