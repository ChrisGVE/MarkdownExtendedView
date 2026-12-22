// SubgraphSpacingTests.swift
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

/// Tests the passes that keep the subgraphs of a flowchart apart and line them up.
final class SubgraphSpacingTests: XCTestCase {

    func testLinearSubgraphsAreCompressed() throws {
        try compareSubgraphPass("compress", changing: 10) { entry, graph, nodes in
            try SubgraphSpacing.compressLinearSubgraphs(graph, nodes: &nodes, config: entry.config)
        }
    }

    func testTopLevelGap() throws {
        try compareSubgraphPass("topLevelGap", changing: 10) { entry, graph, nodes in
            try SubgraphSpacing.enforceTopLevelSubgraphGap(
                graph, nodes: &nodes, theme: entry.theme, config: entry.config
            )
        }
    }

    func testSiblingsAreSeparated() throws {
        try compareSubgraphPass("separate", changing: 50) { entry, graph, nodes in
            try SubgraphSpacing.separateSiblingSubgraphs(
                graph, nodes: &nodes, theme: entry.theme, config: entry.config
            )
        }
    }

    func testDisconnectedTopLevelSubgraphsAreAligned() throws {
        try compareSubgraphPass("alignTopLevel", changing: 3) { _, graph, nodes in
            try SubgraphSpacing.alignDisconnectedTopLevelSubgraphs(graph, nodes: &nodes)
        }
    }

    func testSingleEntryIsAligned() throws {
        try compareSubgraphPass("alignSingleEntry", changing: 3) { entry, graph, nodes in
            try SubgraphSpacing.alignSingleEntryTopLevelSubgraphs(
                graph, nodes: &nodes, config: entry.config
            )
        }
    }

    func testDisconnectedComponentsAreAligned() throws {
        try compareSubgraphPass("alignComponents", changing: 5) { entry, graph, nodes in
            try SubgraphSpacing.alignDisconnectedComponents(
                graph, nodes: &nodes, config: entry.config
            )
        }
    }

    /// The cleanup leaves its result in `nodes` even where the check at its end fails.
    func testCleanupMatchesTheRustRenderer() throws {
        var broken = 0
        for entry in try SubgraphFixtures.cases() {
            var nodes = entry.nodes
            do {
                try SubgraphSpacing.applyFlowchartNodeLayoutCleanup(
                    entry.graph.graph(), nodes: &nodes, theme: entry.theme, config: entry.config
                )
                XCTAssertNil(entry.violationAfterCleanup, entry.name)
            } catch let error as MermaidError {
                let reason = try XCTUnwrap(entry.violationAfterCleanup, entry.name)
                XCTAssertEqual(error, .internalFailure(reason: reason), entry.name)
                broken += 1
            }
            XCTAssertEqual([nodes], entry.results(of: "cleanup"), entry.name)
        }
        XCTAssertGreaterThanOrEqual(broken, 1)
    }

    // MARK: Invariants

    func testBrokenInvariantsMatchTheRustRenderer() throws {
        var broken = 0
        for entry in try SubgraphFixtures.cases() {
            let violation = try SubgraphSpacing.flowchartNodeLayoutViolation(
                entry.graph.graph(), nodes: entry.nodes
            )
            XCTAssertEqual(violation, entry.violation, entry.name)
            if violation != nil { broken += 1 }
        }
        XCTAssertGreaterThanOrEqual(broken, 5)
    }

    func testPositionsHaveToBeFinite() throws {
        var graph = Graph()
        graph.ensureNode("A")
        var nodes = SortedMap<String, NodeLayout>()
        nodes["A"] = RankingFixtures.node("A")
        let changes: [(WritableKeyPath<NodeLayout, Float>, String)] = [
            (\.x, "x"), (\.y, "y"), (\.width, "width"), (\.height, "height"),
        ]
        XCTAssertNil(try SubgraphSpacing.flowchartNodeLayoutViolation(graph, nodes: nodes))
        for (field, name) in changes {
            var broken = nodes
            broken["A"]?[keyPath: field] = .infinity
            XCTAssertEqual(
                try SubgraphSpacing.flowchartNodeLayoutViolation(graph, nodes: broken),
                "flowchart node A has non-finite \(name)"
            )
        }
    }
}
