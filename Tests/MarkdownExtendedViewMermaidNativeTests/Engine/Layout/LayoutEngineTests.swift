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

/// The complete layouts that the Rust renderer recorded, in groups that take a similar time.
///
/// A debug build needs seconds for some of them, so each group has a test class of its own
/// and the classes can run at the same time.
private enum RecordedGroups {
    static let small = [
        "flowchart/basic", "flowchart/cycles", "flowchart/dense", "flowchart/edges",
        "flowchart/styles", "flowchart/subgraph", "flowchart/subgraph_direction",
        "flowchart/subgraph_empty",
    ]
    static let otherKinds = [
        "class/basic", "class/multiplicity", "er/basic", "state/basic", "state/note",
    ]
    static let crowded = ["flowchart/bidirectional_labels", "flowchart/ports"]
    static let complex = ["flowchart/complex"]

    static let fixtures = small + otherKinds + crowded + complex

    /// The sources that show one flowchart in different directions; the others are the rest.
    static func isDirection(_ name: String) -> Bool { name.hasPrefix("direction ") }
}

final class LayoutEngineTests: XCTestCase {

    /// The classes below compare every recording, and each one once.
    func testEveryRecordingIsInAGroup() throws {
        let fixtures = try LayoutRecordings.load("diagrams").map(\.name)
        XCTAssertEqual(fixtures.count, 16)
        XCTAssertEqual(fixtures.sorted(), RecordedGroups.fixtures.sorted())
        let sources = try LayoutRecordings.load("sources").map(\.name)
        XCTAssertGreaterThanOrEqual(sources.count, 15)
        XCTAssertEqual(sources.filter(RecordedGroups.isDirection).count, 3)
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
        let laidOut: [DiagramKind] = [.flowchart, .class, .state, .er, .sequence, .pie, .gantt]
        for kind in DiagramKind.allCases where !laidOut.contains(kind) {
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
}

// MARK: - Comparisons

/// All comparisons are exact.
final class FixtureLayoutTests: XCTestCase {
    func testSmallFlowchartsMatchRust() throws {
        try assertLayoutsMatchRust(of: RecordedGroups.small)
    }

    func testOtherKindsMatchRust() throws {
        try assertLayoutsMatchRust(of: RecordedGroups.otherKinds)
    }
}

final class CrowdedFixtureLayoutTests: XCTestCase {
    func testCrowdedFlowchartsMatchRust() throws {
        try assertLayoutsMatchRust(of: RecordedGroups.crowded)
    }
}

final class ComplexFixtureLayoutTests: XCTestCase {
    func testComplexFlowchartMatchesRust() throws {
        try assertLayoutsMatchRust(of: RecordedGroups.complex)
    }
}

final class DirectionLayoutTests: XCTestCase {
    func testDirectionsMatchRust() throws {
        for recording in try LayoutRecordings.load("sources")
        where RecordedGroups.isDirection(recording.name) {
            try assertSameLayout(recording.computedLayout(), recording)
        }
    }
}

final class SourceLayoutTests: XCTestCase {
    func testOtherSourcesMatchRust() throws {
        for recording in try LayoutRecordings.load("sources")
        where !RecordedGroups.isDirection(recording.name) {
            try assertSameLayout(recording.computedLayout(), recording)
        }
    }
}

private extension XCTestCase {

    /// Compares the layouts of the named sources in `Fixtures/Mermaid`.
    ///
    /// They also get the checks that the layout suite of the Rust renderer makes of these
    /// sources, so that each is laid out only once.
    func assertLayoutsMatchRust(of names: [String]) throws {
        let sources = try ParserFixtures.sources()
        let recordings = try LayoutRecordings.load("diagrams").filter { names.contains($0.name) }
        XCTAssertEqual(recordings.count, names.count)
        for recording in recordings {
            let name = recording.name
            let layout = try recording.computedLayout(of: XCTUnwrap(sources[name], name))
            try assertSameLayout(layout, recording)
            try LayoutChecks.assertWellMade(layout, name)
            if name == "flowchart/bidirectional_labels" {
                LayoutChecks.assertLabelsAreApart(layout, name)
            }
        }
    }

    /// Compare part by part, so that a failure names the first part that differs.
    func assertSameLayout(_ layout: Layout, _ recording: RecordedLayoutCase) throws {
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
