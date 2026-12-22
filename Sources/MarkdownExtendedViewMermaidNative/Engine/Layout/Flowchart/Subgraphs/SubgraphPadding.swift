// SubgraphPadding.swift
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
/// The space between the members of a subgraph and its outline.
struct SubgraphPadding: Equatable {
    /// On the left and on the right.
    var x: Float
    var bottom: Float
    /// Above the members, where the title is.
    var top: Float

    static let none = SubgraphPadding(x: 0, bottom: 0, top: 0)
}

extension Subgraphs {

    /// The padding of a subgraph, whose title is measured first.
    static func subgraphPadding(
        _ subgraph: Subgraph, graph: Graph, theme: Theme, config: LayoutConfig
    ) -> SubgraphPadding {
        subgraphPaddingFromLabel(
            subgraph, graph: graph, theme: theme,
            labelBlock: LayoutText.measureLabel(subgraph.label, theme: theme, config: config)
        )
    }

    /// The padding of a subgraph whose measured title is `labelBlock`.
    ///
    /// A region of a composite state has none.
    static func subgraphPaddingFromLabel(
        _ subgraph: Subgraph, graph: Graph, theme: Theme, labelBlock: TextBlock
    ) -> SubgraphPadding {
        if subgraph.isRegion { return .none }
        let sides = graph.kind == .flowchart
            ? flowchartSidePadding(subgraph, graph: graph, theme: theme)
            : otherSidePadding(graph.kind)
        guard !subgraph.hasBlankLabel else {
            return SubgraphPadding(x: sides.x, bottom: sides.y, top: sides.y)
        }

        let top: Float
        switch graph.kind {
        case .flowchart:
            let titleClearance = Float.maximum(theme.fontSize * 0.75, 10)
            top = Float.maximum(
                sides.y,
                labelBlock.height + LayoutConstants.subgraphLabelGapFlowchart + titleClearance
            )
        case .state:
            top = Float.maximum(
                labelBlock.height + theme.fontSize * LayoutConstants.stateSubgraphTopLabelScale,
                theme.fontSize * LayoutConstants.stateSubgraphTopMinScale
            )
        default:
            top = sides.y + labelBlock.height + LayoutConstants.subgraphLabelGapGeneric
        }
        return SubgraphPadding(x: sides.x, bottom: sides.y, top: top)
    }

    private static func otherSidePadding(_ kind: DiagramKind) -> (x: Float, y: Float) {
        let padding = kind == .state
            ? LayoutConstants.stateSubgraphBasePad : LayoutConstants.genericSubgraphBasePad
        return (padding, padding)
    }

    /// The padding of a flowchart's subgraph, not counting its title.
    ///
    /// It is a little smaller around few nodes in a small diagram, and larger at the
    /// top and bottom when enough edges run inside to close a cycle.
    private static func flowchartSidePadding(
        _ subgraph: Subgraph, graph: Graph, theme: Theme
    ) -> (x: Float, y: Float) {
        let isHorizontal = graph.direction.isHorizontal
        var x = isHorizontal ? LayoutConstants.flowchartPadMain : LayoutConstants.flowchartPadCross
        var y = isHorizontal ? LayoutConstants.flowchartPadCross : LayoutConstants.flowchartPadMain

        let hasInternalCycle =
            internalEdgeCount(subgraph, graph: graph) >= max(subgraph.nodes.count, 1)
        if subgraph.nodes.count <= 3, graph.edges.count <= (isHorizontal ? 20 : 13),
           !graph.edges.contains(where: { ($0.label?.unicodeScalars.count ?? 0) > 24 }) {
            let reduction: Float = hasInternalCycle ? 1 : subgraph.hasBlankLabel ? 0.7 : 0.9
            x *= reduction
            y *= reduction
        }
        if hasInternalCycle { y += Float.maximum(theme.fontSize * 0.75, 10) }
        return (x, y)
    }

    /// The number of edges between two members of `subgraph`.
    private static func internalEdgeCount(_ subgraph: Subgraph, graph: Graph) -> Int {
        let members = Set(subgraph.nodes)
        return graph.edges.reduce(0) { count, edge in
            members.contains(edge.from) && members.contains(edge.to) ? count + 1 : count
        }
    }
}
