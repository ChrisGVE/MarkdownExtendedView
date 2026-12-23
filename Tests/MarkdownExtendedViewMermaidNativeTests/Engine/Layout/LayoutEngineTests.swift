// LayoutEngineTests.swift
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

/// Compares complete layouts with those of the Rust renderer. All comparisons are exact.
final class LayoutEngineTests: XCTestCase {

    func testLayoutsOfTheFixturesMatchRust() throws {
        let sources = try ParserFixtures.sources()
        let recordings = try LayoutRecordings.load("diagrams")
        XCTAssertEqual(recordings.count, 16)
        for recording in recordings {
            let source = try XCTUnwrap(sources[recording.name], recording.name)
            try assertSameLayout(recording.computedLayout(of: source), recording)
        }
    }

    func testLayoutsOfMoreSourcesMatchRust() throws {
        let recordings = try LayoutRecordings.load("sources")
        XCTAssertGreaterThanOrEqual(recordings.count, 15)
        for recording in recordings {
            try assertSameLayout(recording.computedLayout(), recording)
        }
    }

    /// A graph can lack the nodes that its edges name.
    func testMissingNodesAreAdded() throws {
        var graph = try MermaidParser.parse("flowchart LR\nA --> B").graph
        let expected = try layout(of: graph)
        graph.nodes = SortedMap()
        graph.nodeOrder = [:]
        XCTAssertEqual(try layout(of: graph), expected)
    }

    func testKindsWithoutALayoutAreUnsupported() throws {
        for kind in DiagramKind.allCases where ![.flowchart, .class, .state, .er].contains(kind) {
            var graph = Graph()
            graph.kind = kind
            XCTAssertThrowsError(try layout(of: graph)) {
                XCTAssertEqual($0 as? MermaidError, .unsupported(kind))
            }
        }
    }

    private func layout(of graph: Graph) throws -> Layout {
        try LayoutEngine.computeLayout(graph: graph, theme: .modern, config: LayoutConfig())
    }

    /// Compare part by part, so that a failure names the first part that differs.
    private func assertSameLayout(_ layout: Layout, _ recording: RecordedLayoutCase) throws {
        let name = recording.name
        let expected = try XCTUnwrap(recording.layout, name).layout()
        XCTAssertEqual(layout.nodes.keys, expected.nodes.keys, name)
        for (node, other) in zip(layout.nodes.values, expected.nodes.values) where node != other {
            return XCTFail("\(name): node\n\(node)\nbut Rust has\n\(other)")
        }
        XCTAssertEqual(layout.edges.count, expected.edges.count, name)
        for (edge, other) in zip(layout.edges, expected.edges) where edge != other {
            return XCTFail("\(name): edge\n\(edge)\nbut Rust has\n\(other)")
        }
        XCTAssertEqual(layout.subgraphs, expected.subgraphs, name)
        XCTAssertEqual(layout.diagram, expected.diagram, name)
        XCTAssertEqual([layout.width, layout.height], [expected.width, expected.height], name)
        XCTAssertEqual(layout, expected, name)
    }
}
