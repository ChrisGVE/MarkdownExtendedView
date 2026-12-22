// SubgraphFixtures.swift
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

import Foundation

@testable import MarkdownExtendedViewMermaidNative

/// Reads what the Rust renderer, version 0.2.2, did to the nodes of a diagram in each
/// of its subgraph passes.
///
/// `Fixtures/Subgraphs` has two files with one case per line. In `layouts.json`, the
/// nodes are those that the renderer had at four stages of laying out a Mermaid source:
/// measured, placed by rank, cleaned by the spacing passes of flowcharts, and spaced by
/// all passes. The sources are those of `Fixtures/Mermaid`, named `kind/name`, and some
/// with more nesting. In `generated.json`, graph and positions are generated, to reach
/// more of the code.
///
/// Every pass was run by itself on the nodes of each case.
enum SubgraphFixtures {
    private static let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures/Subgraphs", isDirectory: true)

    private static let loaded = Result {
        try ["layouts", "generated"].flatMap { name in
            let data = try Data(contentsOf: folder.appendingPathComponent("\(name).json"))
            return try JSONDecoder().decode([Case].self, from: data)
        }
    }

    static func cases() throws -> [Case] { try loaded.get() }

    struct Case: Decodable {
        var name: String
        var graph: RecordedGraph
        var fontSize: Float
        var nodeSpacing: Float
        var rankSpacing: Float
        var minSpacing: Float
        var before: [RecordedNode]
        /// The nodes that each pass changed. A pass that is missing changed none. The
        /// Rust renderer can have more than one result when it depends on the order of a
        /// hash map; all that were seen are listed.
        var passes: [String: [[RecordedNode]]]
        /// The subgraph around each one.
        var parents: [Int?]
        var anchorIds: [String?]
        var anchorChildren: [String?]
        /// Index, left padding and top padding, by the id of the anchor node.
        var anchorInfo: [String: [Float]]
        /// Sides, bottom and top.
        var paddings: [[Float]]
        var boxes: [RecordedBox]
        /// What a debug build of the Rust renderer reports about `before`.
        var violation: String?
        /// The same about the nodes after the spacing passes of a flowchart.
        var violationAfterCleanup: String?

        var nodes: SortedMap<String, NodeLayout> {
            var nodes = SortedMap<String, NodeLayout>()
            for node in before { nodes[node.layout.id] = node.layout }
            return nodes
        }

        var theme: Theme {
            var theme = Theme.modern
            theme.fontSize = fontSize
            return theme
        }

        var config: LayoutConfig {
            var config = LayoutConfig()
            config.nodeSpacing = nodeSpacing
            config.rankSpacing = rankSpacing
            config.flowchart.autoSpacing.minSpacing = minSpacing
            return config
        }

        /// The nodes after `pass`, for each recorded result.
        func results(of pass: String) -> [SortedMap<String, NodeLayout>] {
            (passes[pass] ?? [[]]).map { changes in
                var nodes = nodes
                for node in changes { nodes[node.layout.id] = node.layout }
                return nodes
            }
        }
    }

    /// Written as id, x, y, width, height, then where needed whether it is hidden and
    /// the index of the box it stands for.
    struct RecordedNode: Decodable {
        var layout: NodeLayout

        init(from decoder: Decoder) throws {
            var values = try decoder.unkeyedContainer()
            let id = try values.decode(String.self)
            let x = try values.decode(Float.self)
            let y = try values.decode(Float.self)
            layout = RankingFixtures.node(
                id, width: try values.decode(Float.self), height: try values.decode(Float.self)
            )
            layout.x = x
            layout.y = y
            layout.hidden = try values.decodeIfPresent(Bool.self) ?? false
            layout.anchorSubgraph = try values.decodeIfPresent(Int.self)
        }
    }

    struct RecordedBox: Decodable {
        var label: String
        var nodes: [String]
        /// x, y, width, height.
        var rect: [Float]
        var labelSize: [Float]
        var style: RecordedStyle
        var icon: String?
    }

    /// Written as fill, stroke, stroke width, text colour, dash pattern, line colour.
    struct RecordedStyle: Decodable {
        var style: NodeStyle

        init(from decoder: Decoder) throws {
            var values = try decoder.unkeyedContainer()
            style = NodeStyle()
            style.fill = try values.decode(String?.self)
            style.stroke = try values.decode(String?.self)
            style.strokeWidth = try values.decode(Float?.self)
            style.textColor = try values.decode(String?.self)
            style.strokeDasharray = try values.decode(String?.self)
            style.lineColor = try values.decode(String?.self)
        }
    }

    struct RecordedGraph: Decodable {
        struct RecordedSubgraph: Decodable {
            var id: String?
            var label: String
            var nodes: [String]
            var direction: String?
            var icon: String?
        }

        var kind: String
        var direction: String
        /// The ids in source order.
        var nodes: [String]
        /// Source, target and label.
        var edges: [[String]]
        var subgraphs: [RecordedSubgraph]
        var classDefs: [String: RecordedStyle]
        var subgraphClasses: [String: [String]]
        var subgraphStyles: [String: RecordedStyle]

        func graph() throws -> Graph {
            var graph = Graph()
            graph.kind = try RankingFixtures.value(kind, of: DiagramKind.allCases)
            graph.direction = try Self.direction(direction)
            for id in nodes { graph.ensureNode(id) }
            graph.edges = edges.map { ends in
                var edge = RankingFixtures.edge(ends[0], ends[1])
                edge.label = ends.count > 2 ? ends[2] : nil
                return edge
            }
            graph.subgraphs = try subgraphs.map {
                Subgraph(
                    id: $0.id, label: $0.label, nodes: $0.nodes,
                    direction: try $0.direction.map(Self.direction), icon: $0.icon
                )
            }
            graph.classDefs = classDefs.mapValues(\.style)
            graph.subgraphClasses = subgraphClasses
            graph.subgraphStyles = subgraphStyles.mapValues(\.style)
            return graph
        }

        private static func direction(_ name: String) throws -> Direction {
            try RankingFixtures.value(name, of: RankingFixtures.directions)
        }
    }
}
