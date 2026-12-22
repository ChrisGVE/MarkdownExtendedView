// RankingFixtures.swift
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

/// Reads the calls recorded in the Rust renderer, version 0.2.2, and builds the
/// values that the Swift functions take from them.
///
/// Each file in `Fixtures/Ranking` holds the calls of one function, one per line,
/// with their arguments and their results. The cases named `kind/name` come from
/// laying out the Mermaid sources in `Fixtures/Mermaid`. The others come from
/// generated graphs, which reach more of the code: cycles, ids outside ASCII,
/// order keys that tie or are missing, ids listed twice.
///
/// Numbers are written with enough digits to give back the same `Float`.
enum RankingFixtures {
    private static let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures/Ranking", isDirectory: true)

    static func cases<Case: Decodable>(_ type: Case.Type, _ name: String) throws -> [Case] {
        let data = try Data(contentsOf: folder.appendingPathComponent("\(name).json"))
        return try JSONDecoder().decode([Case].self, from: data)
    }

    /// The case of an enumeration with the given Rust name.
    static func value<Value>(_ name: String, of values: [Value]) throws -> Value {
        let match = values.first { String(describing: $0).lowercased() == name.lowercased() }
        guard let match else { throw UnknownName(name: name) }
        return match
    }

    struct UnknownName: Error {
        var name: String
    }

    static let directions: [Direction] = [.topDown, .leftRight, .bottomTop, .rightLeft]
    static let shapes: [NodeShape] = [
        .rectangle, .forkJoin, .roundRect, .stadium, .subroutine, .cylinder, .actorBox, .circle,
        .doubleCircle, .diamond, .hexagon, .parallelogram, .parallelogramAlt, .trapezoid,
        .trapezoidAlt, .asymmetric, .mindmapDefault, .text,
    ]

    /// A plain edge.
    static func edge(_ from: String, _ to: String, style: EdgeStyle = .solid) -> Edge {
        Edge(from: from, to: to, directed: true, arrowStart: false, arrowEnd: true, style: style)
    }

    /// A node that is measured but not placed yet.
    static func node(_ id: String, width: Float = 60, height: Float = 36) -> NodeLayout {
        NodeLayout(
            id: id, x: 0, y: 0, width: width, height: height,
            label: TextBlock(lines: [id], width: 20, height: 14), shape: .rectangle,
            style: NodeStyle(), hidden: false
        )
    }

    // MARK: Parts of the recordings

    struct RecordedEdge: Decodable {
        var from: String
        var to: String
        var style: String
        var label: String?
        var startLabel: String?
        var endLabel: String?
        var startKind: String?
        var endKind: String?

        func edge() throws -> Edge {
            var edge = RankingFixtures.edge(
                from, to, style: try value(style, of: [.solid, .dotted, .thick])
            )
            edge.label = label
            edge.startLabel = startLabel
            edge.endLabel = endLabel
            let kinds: [EdgeArrowhead] = [.openTriangle, .classDependency]
            edge.arrowStartKind = try startKind.map { try value($0, of: kinds) }
            edge.arrowEndKind = try endKind.map { try value($0, of: kinds) }
            return edge
        }
    }

    struct RecordedGraph: Decodable {
        var kind: String
        var direction: String
        var nodeOrder: [String: Int]
        var nodes: [String]
        var edges: [RecordedEdge]
        /// The members of each subgraph.
        var subgraphs: [[String]]

        func graph() throws -> Graph {
            var graph = Graph()
            graph.kind = try value(kind, of: DiagramKind.allCases)
            graph.direction = try value(direction, of: directions)
            for id in nodes { graph.nodes[id] = Node(id: id, label: id, shape: .rectangle) }
            graph.nodeOrder = nodeOrder
            graph.edges = try edges.map { try $0.edge() }
            graph.subgraphs = subgraphs.map { Subgraph(label: "Group", nodes: $0) }
            return graph
        }
    }

    struct RecordedNode: Decodable {
        var id: String
        var x: Float
        var y: Float
        var width: Float
        var height: Float
        var hidden: Bool?
        var anchorSubgraph: Int?
    }

    static func nodes(_ recorded: [RecordedNode]) -> SortedMap<String, NodeLayout> {
        var nodes = SortedMap<String, NodeLayout>()
        for entry in recorded {
            var node = self.node(entry.id, width: entry.width, height: entry.height)
            node.x = entry.x
            node.y = entry.y
            node.hidden = entry.hidden ?? false
            node.anchorSubgraph = entry.anchorSubgraph
            nodes[entry.id] = node
        }
        return nodes
    }

    /// The settings that the recorded functions read or change.
    struct RecordedConfig: Decodable, Equatable {
        var nodeSpacing: Float
        var rankSpacing: Float
        var orderPasses: Int
        var autoSpacing: Bool
        var gridRouter: Bool
        var snapPorts: Bool

        init(_ config: LayoutConfig) {
            nodeSpacing = config.nodeSpacing
            rankSpacing = config.rankSpacing
            orderPasses = config.flowchart.orderPasses
            autoSpacing = config.flowchart.autoSpacing.enabled
            gridRouter = config.flowchart.routing.enableGridRouter
            snapPorts = config.flowchart.routing.snapPortsToGrid
        }

        var config: LayoutConfig {
            var config = LayoutConfig()
            config.nodeSpacing = nodeSpacing
            config.rankSpacing = rankSpacing
            config.flowchart.orderPasses = orderPasses
            config.flowchart.autoSpacing.enabled = autoSpacing
            config.flowchart.routing.enableGridRouter = gridRouter
            config.flowchart.routing.snapPortsToGrid = snapPorts
            return config
        }
    }

    struct Size: Decodable, Equatable {
        var width: Float
        var height: Float
    }

    struct Point: Decodable, Equatable {
        var x: Float
        var y: Float
    }
}
