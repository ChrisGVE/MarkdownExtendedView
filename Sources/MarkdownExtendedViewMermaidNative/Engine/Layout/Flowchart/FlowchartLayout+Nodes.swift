// FlowchartLayout+Nodes.swift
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

extension FlowchartLayout {

    /// Every node of `graph` at its size, by id. None has a position yet.
    ///
    /// `config` holds the settings before they are adapted to the sizes found here.
    static func measuredNodes(
        _ graph: Graph, theme: Theme, config: LayoutConfig
    ) throws -> SortedMap<String, NodeLayout> {
        var labelConfig = config
        if graph.kind == .class { labelConfig.labelLineHeight = config.classLabelLineHeight }

        var nodes = SortedMap<String, NodeLayout>()
        for (id, node) in graph.nodes {
            try Task.checkCancellation()
            // Unlike other labels, these have the font size of the theme even where that
            // is below 16.
            let label = LayoutText.measureLabel(
                node.label, fontSize: theme.fontSize, config: labelConfig, wrap: true,
                fontFamily: theme.fontFamily
            )
            let size = NodeSizing.shapeSize(
                node.shape, label: label, config: config, theme: theme, kind: graph.kind
            )
            nodes[id] = NodeLayouts.buildNodeLayout(
                node, label: label, width: size.width, height: size.height,
                style: style(of: node, label: label, graph: graph, theme: theme), graph: graph
            )
        }
        if graph.kind == .state { resizeStateMarkers(&nodes, theme: theme) }
        return nodes
    }

    /// The style of a node. The bar of a fork or join is solid unless the source gives
    /// it other colours.
    private static func style(
        of node: Node, label: TextBlock, graph: Graph, theme: Theme
    ) -> NodeStyle {
        var style = NodeStyles.resolveNodeStyle(node.id, graph: graph)
        if graph.kind == .state, node.shape == .forkJoin, NodeSizing.isEmpty(label) {
            style.fill = style.fill ?? theme.lineColor
            style.stroke = style.stroke ?? theme.lineColor
            style.strokeWidth = style.strokeWidth ?? 1
        }
        return style
    }

    /// Give the start and end markers of a state diagram a size that suits the mean
    /// height of the other nodes.
    private static func resizeStateMarkers(
        _ nodes: inout SortedMap<String, NodeLayout>, theme: Theme
    ) {
        var totalHeight: Float = 0
        var count = 0
        for (_, node) in nodes where !isStateMarker(node) {
            totalHeight += node.height
            count += 1
        }
        if count == nodes.count { return }

        let meanHeight = count > 0
            ? totalHeight / Float(count) : theme.fontSize * LayoutConstants.stateDefaultHeightScale
        let size = FlowchartPolicy.clamp(
            meanHeight / LayoutConstants.stateMarkerDiv,
            theme.fontSize * LayoutConstants.stateMarkerMinScale,
            theme.fontSize * LayoutConstants.stateMarkerMaxScale
        )
        nodes.updateValues { _, node in
            guard isStateMarker(node) else { return }
            node.width = size
            node.height = size
        }
    }

    /// Whether a node of a state diagram marks where it starts or ends.
    private static func isStateMarker(_ node: NodeLayout) -> Bool {
        (node.shape == .circle || node.shape == .doubleCircle) && NodeSizing.isEmpty(node.label)
    }
}
