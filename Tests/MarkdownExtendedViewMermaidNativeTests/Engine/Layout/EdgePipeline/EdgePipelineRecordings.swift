// EdgePipelineRecordings.swift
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
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// Reads what the Rust renderer, version 0.2.2, recorded in `Fixtures/EdgePipeline`:
/// the arguments of its function `build_routed_edges` and what each step made of them.
///
/// - `diagrams.json`: the flowchart, class, state and entity-relationship sources in
///   `Fixtures/Mermaid`.
/// - `sources.json`: more sources, with edges to subgraphs, loops, edges in both
///   directions and long labels.
/// - `scenes.json`: generated nodes and edges, with settings, node shapes and edges
///   that the sources do not have.
///
/// Numbers are written with as many digits as identify a 32-bit value, so that they
/// can be compared exactly.
enum EdgePipelineRecordings {
    static func scenes(_ name: String) throws -> [RecordedPipeline] {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/EdgePipeline", isDirectory: true)
        let data = try Data(contentsOf: folder.appendingPathComponent("\(name).json"))
        return try JSONDecoder().decode([RecordedPipeline].self, from: data)
    }

    /// The case of an enumeration with the given name.
    static func value<Value>(named name: String, in values: [Value]) throws -> Value {
        try XCTUnwrap(values.first { "\($0)" == name }, name)
    }

    static func point(_ numbers: [Float]) -> LayoutPoint {
        LayoutPoint(x: numbers[0], y: numbers[1])
    }
}

/// The recorded steps of one diagram. A field that is absent was empty or false.
struct RecordedPipeline: Decodable {
    struct Settings: Decodable {
        var nodeSpacing: Float
        var gridCell: Float
        var gridRouter: Bool
        var snapPorts: Bool
        /// The pad's ratio to the length of a side, its least and its largest value.
        var portPads: [Float]
        var sideBias: Float
    }

    struct Text: Decodable {
        var lines: [String]
        var size: [Float]

        var block: TextBlock { TextBlock(lines: lines, width: size[0], height: size[1]) }
    }

    struct Node: Decodable {
        var id: String
        var shape: String
        var box: [Float]
        var hidden: Bool?
        var anchorSubgraph: Int?
        var label: Text
    }

    struct Group: Decodable {
        var label: String
        var box: [Float]
        var size: [Float]
        var nodes: [String]
        var stroke: String?
        var fill: String?
    }

    struct Connection: Decodable {
        var from: String
        var to: String
        var label: String?
        var startLabel: String?
        var endLabel: String?
        var directed: Bool?
        var arrowStart: Bool?
        var arrowEnd: Bool?
        var arrowStartKind: String?
        var arrowEndKind: String?
        var startDecoration: String?
        var endDecoration: String?
        var style: String
    }

    struct Style: Decodable {
        var stroke: String?
        var strokeWidth: Float?
        var dasharray: String?
        var labelColor: String?

        var value: EdgeStyleOverride {
            EdgeStyleOverride(
                stroke: stroke, strokeWidth: strokeWidth, dasharray: dasharray, labelColor: labelColor
            )
        }
    }

    struct IndexedStyle: Decodable {
        var edge: Int
        var style: Style
    }

    struct Port: Decodable {
        var sides: [String]
        var offsets: [Float]
    }

    struct Lanes: Decodable {
        var index: [Int]
        var total: [Int]
        var cross: [Float]
        var offsets: [Float]
    }

    /// The place reserved for the label of an edge.
    struct Reserved: Decodable, Equatable {
        var edge: Int
        var index: Int
        var id: String
        var center: [Float]
        var box: [Float]
    }

    struct PathChange: Decodable {
        var edge: Int
        var path: [Float]
    }

    /// The paths that differ from those of the step before, and all label centres.
    struct Paths: Decodable {
        var paths: [PathChange]
        var anchors: [[Float]?]?
    }

    struct Plan: Decodable {
        struct Port: Decodable {
            var edge: Int
            var from: String
            var to: String
            var start: [Float]
            var end: [Float]
            var stub: Float
        }

        struct Bundle: Decodable {
            var key: [String]
            /// Edge, lane, number of lanes, offset of the lane, cross offset, sum.
            var lanes: [[Float]]
        }

        var isConsistent: Bool
        var ports: [Port]
        var bundles: [Bundle]
        var approaches: [[String]]
    }

    var name: String
    var kind: String
    var direction: String
    var settings: Settings
    /// Node ids in the order of the source.
    var nodeOrder: [String]
    var graphNodes: [String]
    /// The members of each subgraph of the source.
    var graphSubgraphs: [[String]]
    var nodes: [Node]
    var subgraphs: [Group]
    var edges: [Connection]
    var edgeStyles: [IndexedStyle]
    var edgeStyleDefault: Style?
    var layoutNodeCount: Int
    var isTiny: Bool?
    var labels: [Text?]?
    var startLabels: [Text?]?
    var endLabels: [Text?]?

    var ports: [Port]
    var lanes: Lanes
    var order: [Int]
    /// The reserved places before the first edge is routed, and after the last one.
    var reserved: [Reserved]
    var reservedRouted: [Reserved]
    var routed: Paths
    var cleaned: Paths
    var final: Paths
    /// Recorded for flowcharts only.
    var plan: Plan?
    var edgeStylesResolved: [Style]
}

extension RecordedPipeline {
    func input() throws -> EdgePipeline.Input {
        func blocks(_ recorded: [Text?]?) -> [TextBlock?] {
            recorded.map { $0.map { $0?.block } } ?? Array(repeating: nil, count: edges.count)
        }
        return EdgePipeline.Input(
            graph: try graph(), nodes: try nodeLayouts(), subgraphs: subgraphLayouts(), config: config(),
            layoutNodeCount: layoutNodeCount, labels: blocks(labels), startLabels: blocks(startLabels),
            endLabels: blocks(endLabels), isTinyGraph: isTiny ?? false
        )
    }

    private func config() -> LayoutConfig {
        var config = LayoutConfig()
        config.nodeSpacing = settings.nodeSpacing
        config.flowchart.routing.gridCell = settings.gridCell
        config.flowchart.routing.enableGridRouter = settings.gridRouter
        config.flowchart.routing.snapPortsToGrid = settings.snapPorts
        config.flowchart.portPadRatio = settings.portPads[0]
        config.flowchart.portPadMin = settings.portPads[1]
        config.flowchart.portPadMax = settings.portPads[2]
        config.flowchart.portSideBias = settings.sideBias
        return config
    }

    private func graph() throws -> Graph {
        var graph = Graph()
        graph.kind = try EdgePipelineRecordings.value(named: kind, in: DiagramKind.allCases)
        graph.direction = try EdgePipelineRecordings.value(
            named: direction, in: [.topDown, .leftRight, .bottomTop, .rightLeft] as [Direction]
        )
        for id in graphNodes { graph.ensureNode(id) }
        graph.nodeOrder = Dictionary(uniqueKeysWithValues: nodeOrder.enumerated().map { ($1, $0) })
        graph.subgraphs = graphSubgraphs.map {
            Subgraph(id: nil, label: "", nodes: $0, direction: nil, icon: nil)
        }
        graph.edges = try edges.map { try $0.edge }
        graph.edgeStyleDefault = edgeStyleDefault?.value
        for entry in edgeStyles { graph.edgeStyles[entry.edge] = entry.style.value }
        return graph
    }

    private func nodeLayouts() throws -> SortedMap<String, NodeLayout> {
        var layouts = SortedMap<String, NodeLayout>()
        for node in nodes {
            layouts[node.id] = RoutingRecordings.node(
                node.id, RoutingRecordings.rect(node.box), shape: try RoutingRecordings.shape(named: node.shape),
                label: node.label.block, hidden: node.hidden ?? false, anchorSubgraph: node.anchorSubgraph
            )
        }
        return layouts
    }

    private func subgraphLayouts() -> [SubgraphLayout] {
        subgraphs.map { group in
            var style = NodeStyle()
            style.stroke = group.stroke
            style.fill = group.fill
            return SubgraphLayout(
                label: group.label,
                labelBlock: TextBlock(lines: [group.label], width: group.size[0], height: group.size[1]),
                nodes: group.nodes, x: group.box[0], y: group.box[1], width: group.box[2],
                height: group.box[3], style: style, icon: nil
            )
        }
    }
}

extension RecordedPipeline.Connection {
    var edge: Edge {
        get throws {
            let arrowheads: [EdgeArrowhead] = [.openTriangle, .classDependency]
            let decorations: [EdgeDecoration] = [
                .circle, .cross, .diamond, .diamondFilled, .crowsFootOne, .crowsFootZeroOne, .crowsFootMany,
                .crowsFootZeroMany,
            ]
            func value<Value>(_ name: String?, in values: [Value]) throws -> Value? {
                try name.map { try EdgePipelineRecordings.value(named: $0, in: values) }
            }
            return Edge(
                from: from, to: to, label: label, startLabel: startLabel, endLabel: endLabel,
                directed: directed ?? false, arrowStart: arrowStart ?? false, arrowEnd: arrowEnd ?? false,
                arrowStartKind: try value(arrowStartKind, in: arrowheads),
                arrowEndKind: try value(arrowEndKind, in: arrowheads),
                startDecoration: try value(startDecoration, in: decorations),
                endDecoration: try value(endDecoration, in: decorations),
                style: try EdgePipelineRecordings.value(
                    named: style, in: [.solid, .dotted, .thick] as [EdgeStyle]
                )
            )
        }
    }
}
