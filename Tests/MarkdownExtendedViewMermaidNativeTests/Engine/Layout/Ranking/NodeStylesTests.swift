// NodeStylesTests.swift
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

import XCTest

@testable import MarkdownExtendedViewMermaidNative

final class NodeStylesTests: XCTestCase {

    func testEdgeStyleMergesTheDefaultAndTheEdgesOwn() {
        var graph = Graph()
        graph.edgeStyleDefault = EdgeStyleOverride(stroke: "#111111", labelColor: "#222222")
        graph.edgeStyles[0] = EdgeStyleOverride(strokeWidth: 4)
        XCTAssertEqual(
            NodeStyles.resolveEdgeStyle(0, graph: graph),
            EdgeStyleOverride(stroke: "#111111", strokeWidth: 4, labelColor: "#222222")
        )
    }

    private struct NodeCase: Decodable {
        var name: String
        var classes: [RecordedStyle]
        var own: RecordedStyle?
        var result: RecordedStyle
    }

    func testNodeStylesMatchTheRustRenderer() throws {
        for entry in try RankingFixtures.cases(NodeCase.self, "node-styles") {
            var graph = Graph()
            for (index, style) in entry.classes.enumerated() {
                graph.classDefs["c\(index)"] = style.nodeStyle
            }
            if !entry.classes.isEmpty {
                graph.nodeClasses["n"] = ["undefined"] + entry.classes.indices.map { "c\($0)" }
            }
            graph.nodeStyles["n"] = entry.own?.nodeStyle
            XCTAssertEqual(
                NodeStyles.resolveNodeStyle("n", graph: graph), entry.result.nodeStyle, entry.name
            )
        }
    }

    private struct EdgeCase: Decodable {
        var name: String
        var `default`: RecordedStyle?
        var own: RecordedStyle?
        var result: RecordedStyle
    }

    func testEdgeStylesMatchTheRustRenderer() throws {
        for entry in try RankingFixtures.cases(EdgeCase.self, "edge-styles") {
            var graph = Graph()
            graph.edgeStyleDefault = entry.default?.edgeStyle
            graph.edgeStyles[3] = entry.own?.edgeStyle
            // The width of the default style is taken as it is, even when it is not a
            // number. Such a width is not equal to itself, so the text is compared.
            XCTAssertEqual(
                "\(NodeStyles.resolveEdgeStyle(3, graph: graph))", "\(entry.result.edgeStyle)",
                entry.name
            )
        }
    }

    private struct BuiltCase: Decodable {
        struct Node: Decodable {
            var id: String
            var lines: [String]
            var label: RankingFixtures.Size
            var size: RankingFixtures.Size
            var shape: String
            var style: RecordedStyle
            var link: String?
        }

        /// The fixture and the word `nodes`.
        var name: String
        var nodes: [Node]
        var edgeStyles: [RecordedStyle]
    }

    /// Parses, measures and styles the flowchart sources without recorded input.
    func testFlowchartNodesMatchTheRustRenderer() throws {
        let sources = try ParserFixtures.sources()
        let cases = try RankingFixtures.cases(BuiltCase.self, "built-nodes")
        XCTAssertEqual(cases.count, 11)
        for entry in cases {
            let source = try XCTUnwrap(sources[String(entry.name.dropLast(" nodes".count))])
            let graph = try MermaidParser.parse(source).graph
            let nodes = try NodeLayouts.buildGraphNodeLayouts(
                graph, theme: .modern, config: LayoutConfig()
            )
            XCTAssertEqual(nodes.keys, entry.nodes.map(\.id), entry.name)
            for (node, expected) in zip(nodes.values, entry.nodes) {
                let label = TextBlock(
                    lines: expected.lines, width: expected.label.width,
                    height: expected.label.height
                )
                XCTAssertEqual(node.label, label, "\(entry.name) \(node.id)")
                XCTAssertEqual(node.width, expected.size.width, "\(entry.name) \(node.id)")
                XCTAssertEqual(node.height, expected.size.height, "\(entry.name) \(node.id)")
                XCTAssertEqual(
                    node.shape,
                    try RankingFixtures.value(expected.shape, of: RankingFixtures.shapes)
                )
                XCTAssertEqual(node.style, expected.style.nodeStyle, "\(entry.name) \(node.id)")
                XCTAssertEqual(node.link?.url, expected.link)
            }
            XCTAssertEqual(
                graph.edges.indices.map { NodeStyles.resolveEdgeStyle($0, graph: graph) },
                entry.edgeStyles.map(\.edgeStyle), entry.name
            )
        }
    }
}

/// A recorded style of a node or an edge, with the properties of either.
private struct RecordedStyle: Decodable {
    var fill: String?
    var stroke: String?
    var textColor: String?
    /// The bit pattern, because a width can be other than a finite number.
    var strokeWidth: UInt32?
    var dash: String?
    var lineColor: String?
    var labelColor: String?

    var nodeStyle: NodeStyle {
        NodeStyle(
            fill: fill, stroke: stroke, textColor: textColor,
            strokeWidth: strokeWidth.map(Float.init(bitPattern:)), strokeDasharray: dash,
            lineColor: lineColor
        )
    }

    var edgeStyle: EdgeStyleOverride {
        EdgeStyleOverride(
            stroke: stroke, strokeWidth: strokeWidth.map(Float.init(bitPattern:)),
            dasharray: dash, labelColor: labelColor
        )
    }
}
