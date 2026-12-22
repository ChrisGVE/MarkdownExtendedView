// RoutingRecordings.swift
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

/// Reads what the Rust renderer, version 0.2.2, recorded in `Fixtures/Routing`.
///
/// - `diagrams.json`: every call of the edge router and of the path cleanup made for
///   the flowchart, class, state and entity-relationship sources in
///   `Fixtures/Mermaid`.
/// - `scenes.json`: the same for generated nodes and edges, with options, node
///   shapes and obstacles that the diagrams do not have.
/// - `cleanup.json`: the path cleanup on generated paths with needless turns.
/// - `functions.json`: arguments and results of single functions.
///
/// Numbers are written with as many digits as identify a 32-bit value, so that they
/// can be compared exactly.
enum RoutingRecordings {
    static func scenes(_ name: String) throws -> [RecordedScene] {
        try JSONDecoder().decode([RecordedScene].self, from: data(name))
    }

    static func functions() throws -> RecordedFunctions {
        try JSONDecoder().decode(RecordedFunctions.self, from: data("functions"))
    }

    private static func data(_ name: String) throws -> Data {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Routing", isDirectory: true)
        return try Data(contentsOf: folder.appendingPathComponent("\(name).json"))
    }

    /// The points written as `x, y, x, y, …`.
    static func points(_ numbers: [Float]) -> [LayoutPoint] {
        stride(from: 0, to: numbers.count - 1, by: 2).map {
            LayoutPoint(x: numbers[$0], y: numbers[$0 + 1])
        }
    }

    static func rect(_ numbers: [Float]) -> LayoutRect {
        LayoutRect(x: numbers[0], y: numbers[1], width: numbers[2], height: numbers[3])
    }

    /// The outlines, in the order in which `functions.json` numbers them.
    static let shapes: [NodeShape] = [
        .rectangle, .forkJoin, .roundRect, .stadium, .subroutine, .cylinder, .actorBox, .circle,
        .doubleCircle, .diamond, .hexagon, .parallelogram, .parallelogramAlt, .trapezoid,
        .trapezoidAlt, .asymmetric, .mindmapDefault, .text,
    ]

    static func shape(named name: String) throws -> NodeShape {
        try XCTUnwrap(shapes.first { "\($0)" == name }, name)
    }

    static func side(named name: String) throws -> EdgeSide {
        try XCTUnwrap([EdgeSide.left, .right, .top, .bottom].first { "\($0)" == name }, name)
    }

    static func node(
        _ id: String, _ box: LayoutRect, shape: NodeShape = .rectangle, label: TextBlock? = nil,
        hidden: Bool = false, anchorSubgraph: Int? = nil
    ) -> NodeLayout {
        NodeLayout(
            id: id, x: box.x, y: box.y, width: box.width, height: box.height,
            label: label ?? TextBlock(lines: [""], width: 0, height: 0), shape: shape,
            style: NodeStyle(), link: nil, anchorSubgraph: anchorSubgraph, hidden: hidden, icon: nil
        )
    }

    static func edge(from: String, to: String) -> Edge {
        Edge(
            from: from, to: to, label: nil, startLabel: nil, endLabel: nil, directed: true,
            arrowStart: false, arrowEnd: true, arrowStartKind: nil, arrowEndKind: nil,
            startDecoration: nil, endDecoration: nil, style: .solid
        )
    }
}

/// One diagram: its layout before routing, then every call in order.
struct RecordedScene: Decodable {
    struct Node: Decodable {
        var id: String
        var shape: String
        var box: [Float]
        var hidden: Bool
        var anchorSubgraph: Int?
        var labelSize: [Float]
        var labelLines: [String]
    }

    struct Subgraph: Decodable {
        var label: String
        var box: [Float]
        var labelSize: [Float]
        var nodes: [String]
        var stroke: String?
        var fill: String?
    }

    struct RecordedObstacle: Decodable {
        var id: String
        var box: [Float]
        var members: [String]?

        var obstacle: Obstacle {
            Obstacle(id: id, rect: RoutingRecordings.rect(box), members: members.map(Set.init))
        }
    }

    /// The box of an edge end that is not the box of the node.
    struct End: Decodable {
        var box: [Float]
        var shape: String
    }

    struct LabelChange: Decodable {
        var index: Int
        var obstacle: RecordedObstacle
    }

    /// One call of the edge router.
    struct Step: Decodable {
        var edge: Int
        var from: End?
        var to: End?
        var baseOffset: Float
        var startSide: String
        var endSide: String
        var offsets: [Float]
        var stub: Float
        var insets: [Float]
        var fast: Bool
        var shorterTies: Bool
        var forceVia: Bool
        var coarseRetry: Bool
        var clearance: Float
        var labelId: String?
        var labelCenter: [Float]?
        var labelIndex: Int?
        /// Label obstacles that differ from those of the call before.
        var labelChanges: [LabelChange]?
        var occupancy: Bool
        var grid: Bool
        var existing: Bool
        var result: [Float]
        /// The path that the diagram keeps, which later edges then avoid. Absent when
        /// another call for the same edge follows.
        var kept: [Float]?
    }

    struct PathChange: Decodable {
        var index: Int
        var path: [Float]
    }

    /// The paths after one pass of the cleanup, as changes to those before it.
    struct Cleanup: Decodable {
        var pass: String
        var changes: [PathChange]?
    }

    var name: String
    var kind: String
    var direction: String
    var nodeSpacing: Float
    var gridCell: Float
    /// Whether the grid router is on. The renderer turns it off for some dense
    /// flowcharts.
    var gridRouter: Bool
    var nodes: [Node]
    var subgraphs: [Subgraph]
    var edges: [[String]]
    var obstacles: [RecordedObstacle]
    var labelObstacles: [RecordedObstacle]
    var occupancyCell: Float?
    /// Whether the diagram was routed with a grid. Without one although the grid router
    /// is on, the grid would have been too large, or the diagram has only a few nodes.
    var hasGrid: Bool
    var steps: [Step]
    var cleanup: [Cleanup]

    func layoutConfig() -> LayoutConfig {
        var config = LayoutConfig()
        config.nodeSpacing = nodeSpacing
        config.flowchart.routing.gridCell = gridCell
        config.flowchart.routing.enableGridRouter = gridRouter
        return config
    }

    func graph() throws -> Graph {
        var graph = Graph()
        graph.kind = try XCTUnwrap(DiagramKind.allCases.first { "\($0)" == kind }, kind)
        graph.direction = try XCTUnwrap(
            [Direction.topDown, .leftRight, .bottomTop, .rightLeft].first { "\($0)" == direction }, direction
        )
        graph.edges = edges.map { RoutingRecordings.edge(from: $0[0], to: $0[1]) }
        return graph
    }

    func nodeLayouts() throws -> SortedMap<String, NodeLayout> {
        var layouts = SortedMap<String, NodeLayout>()
        for node in nodes {
            layouts[node.id] = RoutingRecordings.node(
                node.id, RoutingRecordings.rect(node.box), shape: try RoutingRecordings.shape(named: node.shape),
                label: TextBlock(lines: node.labelLines, width: node.labelSize[0], height: node.labelSize[1]),
                hidden: node.hidden, anchorSubgraph: node.anchorSubgraph
            )
        }
        return layouts
    }

    func subgraphLayouts() -> [SubgraphLayout] {
        subgraphs.map { subgraph in
            var style = NodeStyle()
            style.stroke = subgraph.stroke
            style.fill = subgraph.fill
            return SubgraphLayout(
                label: subgraph.label,
                labelBlock: TextBlock(
                    lines: [subgraph.label], width: subgraph.labelSize[0], height: subgraph.labelSize[1]
                ),
                nodes: subgraph.nodes,
                x: subgraph.box[0], y: subgraph.box[1], width: subgraph.box[2], height: subgraph.box[3],
                style: style, icon: nil
            )
        }
    }
}

/// Arguments and results of single functions. A row of numbers holds the arguments
/// first, then the results; a truth value is 0 or 1.
struct RecordedFunctions: Decodable {
    /// One path and what the path functions make of it.
    struct Path: Decodable {
        var path: [Float]
        var via: [Float]
        var progress: Float
        var compressed: [Float]
        var inserted: [Float]
        var point: [Float]?
        var bends: Int
        var length: Float
        var distance: Float?
    }

    var edgeSides: [[Float]]
    var edgeSidesBalanced: [[Float]]
    var ports: [[Float]]
    var segments: [[Float]]
    var paths: [Path]
}
