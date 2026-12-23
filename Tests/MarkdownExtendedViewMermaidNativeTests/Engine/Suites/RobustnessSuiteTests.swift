// RobustnessSuiteTests.swift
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

/// Graphs that no parser makes, and texts that need care: the robustness suite and the suite
/// of visual issues of the Rust renderer, for the kinds that are laid out as graphs.
final class RobustnessSuiteTests: XCTestCase {

    private func labeledEdge(_ from: String, _ to: String) -> Edge {
        var edge = RankingFixtures.edge(from, to, style: .dotted)
        edge.label = "label with <xml> & unicode 🦀"
        edge.startLabel = "start"
        edge.endLabel = "end"
        return edge
    }

    /// Lays out and draws `graph`, and checks both.
    private func assertDrawable(_ graph: Graph, _ name: String, line: UInt = #line) throws {
        let layout = try LayoutEngine.computeLayout(graph: graph, theme: .modern, config: LayoutConfig())
        try LayoutChecks.assertDrawable(layout, name, line: line)
    }

    /// Edges, a subgraph and a note name nodes that the graph does not have.
    func testGraphsThatNameMissingNodesAreDrawn() throws {
        for kind in [DiagramKind.flowchart, .class, .state, .er] {
            var graph = Graph()
            graph.kind = kind
            graph.direction = .leftRight
            graph.ensureNode("visible", label: "Visible <&>", shape: .rectangle)
            graph.edges = [
                labeledEdge("missing_from", "missing_to"), labeledEdge("visible", "missing_to"),
            ]
            graph.subgraphs = [
                Subgraph(
                    id: "sg", label: "Subgraph <&>", nodes: ["visible", "missing_member"],
                    direction: .topDown
                ),
            ]
            graph.stateNotes = [
                StateNote(position: .rightOf, target: "missing_state", label: "missing target note"),
            ]
            try assertDrawable(graph, kind.rawValue)
        }
    }

    func testLineWidthsThatAreNotFiniteAreNotWritten() throws {
        var graph = Graph()
        graph.ensureNode("A", label: "A", shape: .rectangle)
        graph.ensureNode("B", label: "B", shape: .rectangle)
        graph.edges = [labeledEdge("A", "B")]
        graph.nodeStyles["A"] = NodeStyle(strokeWidth: .nan)
        graph.edgeStyles[0] = EdgeStyleOverride(strokeWidth: .infinity)
        try assertDrawable(graph, "styled")
    }

    func testMathInLabelsIsReadable() throws {
        let source = #"""
            graph LR
                  A["$$x^2$$"] -->|"$$\sqrt{x+3}$$"| B("$$\frac{1}{2}$$")
                  A -->|"$$\overbrace{a+b+c}^{\text{note}}$$"| C("$$\pi r^2$$")
            """#
        let svg = try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern))
        for text in ["x²", "√", "(1)/(2)", "π r²"] {
            XCTAssertTrue(svg.contains(text), text)
        }
        for command in ["$$", "\\sqrt", "\\frac"] {
            XCTAssertFalse(svg.contains(command), command)
        }
    }

    /// From the tests of the strict functions, which report mistakes in a source.
    func testSourceWithoutMistakesIsDrawn() throws {
        let svg = try MermaidEngine.renderSVG("flowchart LR\nA --> B\n", config: MermaidConfig(theme: .modern))
        LayoutChecks.assertDocument(svg, "two nodes")
    }
}
