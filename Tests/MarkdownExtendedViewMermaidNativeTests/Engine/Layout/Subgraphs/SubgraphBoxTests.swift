// SubgraphBoxTests.swift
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

/// Tests nesting, padding and boxes, which are computed from placed nodes.
final class SubgraphBoxTests: XCTestCase {

    func testTreeMatchesTheRustRenderer() throws {
        for entry in try SubgraphFixtures.cases() {
            let tree = try SubgraphTree(entry.graph.graph())
            XCTAssertEqual(tree.parents, entry.parents, entry.name)
            XCTAssertEqual(
                tree.topLevel, entry.parents.indices.filter { entry.parents[$0] == nil }, entry.name
            )
        }
    }

    func testPaddingMatchesTheRustRenderer() throws {
        for entry in try SubgraphFixtures.cases() {
            let graph = try entry.graph.graph()
            for (subgraph, expected) in zip(graph.subgraphs, entry.paddings) {
                let padding = Subgraphs.subgraphPadding(
                    subgraph, graph: graph, theme: entry.theme, config: entry.config
                )
                XCTAssertEqual([padding.x, padding.bottom, padding.top], expected, entry.name)
            }
        }
    }

    func testBoxesMatchTheRustRenderer() throws {
        for entry in try SubgraphFixtures.cases() {
            let boxes = try Subgraphs.buildSubgraphLayouts(
                entry.graph.graph(), nodes: entry.nodes, theme: entry.theme, config: entry.config
            )
            XCTAssertEqual(boxes.count, entry.boxes.count, entry.name)
            for (box, expected) in zip(boxes, entry.boxes) {
                let name = "\(entry.name) \(expected.label)"
                XCTAssertEqual(box.label, expected.label, name)
                XCTAssertEqual(box.nodes, expected.nodes, name)
                XCTAssertEqual([box.x, box.y, box.width, box.height], expected.rect, name)
                XCTAssertEqual(
                    [box.labelBlock.width, box.labelBlock.height], expected.labelSize, name
                )
                XCTAssertEqual(box.style, expected.style.style, name)
                XCTAssertEqual(box.icon, expected.icon, name)
            }
        }
    }

    func testNonMembersArePushedOut() throws {
        try compareSubgraphPass("nonMembers", changing: 20) { entry, graph, nodes in
            try Subgraphs.pushNonMembersOutOfSubgraphs(
                graph, nodes: &nodes, theme: entry.theme, config: entry.config
            )
        }
    }

    func testBoxSurroundsAnInnerBoxThatIsWiderThanItsNodes() throws {
        var diagram = SmallDiagram()
        diagram.add("A", x: 0, y: 0, height: 24)
        diagram.add("B", x: 40, y: 0, height: 24)
        diagram.add("C", x: 160, y: 0, height: 24)
        diagram.graph.subgraphs = [
            Subgraph(id: "parent", label: "Parent", nodes: ["A", "B", "C"]),
            Subgraph(id: "child", label: "A very wide child label", nodes: ["A", "B"]),
        ]
        let boxes = try Subgraphs.buildSubgraphLayouts(
            diagram.graph, nodes: diagram.nodes, theme: .modern, config: LayoutConfig()
        )
        let parent = try XCTUnwrap(boxes.first { $0.label == "Parent" })
        let child = try XCTUnwrap(boxes.first { $0.label != "Parent" })
        XCTAssertLessThanOrEqual(parent.x, child.x - 11.5)
        XCTAssertGreaterThanOrEqual(parent.x + parent.width, child.x + child.width + 11.5)
    }
}
