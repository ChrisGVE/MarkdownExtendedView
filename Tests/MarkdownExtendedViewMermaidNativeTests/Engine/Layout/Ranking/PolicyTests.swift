// PolicyTests.swift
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

final class PolicyTests: XCTestCase {

    private func graph(_ ids: [String], _ edges: [(String, String)] = []) -> Graph {
        var graph = Graph()
        for id in ids { graph.ensureNode(id) }
        graph.edges = edges.map { RankingFixtures.edge($0, $1) }
        return graph
    }

    func testDisabledAutoSpacingKeepsTheGivenSpacing() {
        var nodes = SortedMap<String, NodeLayout>()
        nodes["A"] = RankingFixtures.node("A")
        var config = LayoutConfig()
        config.nodeSpacing = 180
        config.rankSpacing = 180
        config.flowchart.autoSpacing.enabled = false
        FlowchartPolicy.applyMeasuredSpacingHeuristics(
            graph(["A"]), theme: .modern, config: &config, nodes: nodes
        )
        XCTAssertEqual(config.nodeSpacing, 180)
        XCTAssertEqual(config.rankSpacing, 180)
    }

    func testTinyGraphsHaveNoCycle() {
        let ids = ["A", "B", "C"]
        let chain = [("A", "B"), ("B", "C")]
        XCTAssertTrue(FlowchartPolicy.isTinyGraphLayout(graph(ids, chain)))
        XCTAssertFalse(FlowchartPolicy.isTinyGraphLayout(graph(ids, chain + [("C", "A")])))
        XCTAssertFalse(FlowchartPolicy.isTinyGraphLayout(graph(ids, [("B", "B")])))
        XCTAssertTrue(
            FlowchartPolicy.isTinyGraphLayout(
                graph(["A", "B", "C", "D"], [("A", "B"), ("A", "C"), ("B", "D"), ("C", "D")])
            )
        )
        XCTAssertFalse(FlowchartPolicy.isTinyGraphLayout(graph(["A", "B", "C", "D", "E"])))
    }

    private struct InitialCase: Decodable {
        var name: String
        var graph: RankingFixtures.RecordedGraph
        var before: RankingFixtures.RecordedConfig
        var after: RankingFixtures.RecordedConfig
        var tiny: Bool
    }

    func testInitialSettingsMatchTheRustRenderer() throws {
        let cases = try RankingFixtures.cases(InitialCase.self, "initial-policies")
        XCTAssertGreaterThan(cases.count, 70)
        for entry in cases {
            let graph = try entry.graph.graph()
            let config = FlowchartPolicy.applyInitialConfigHeuristics(
                graph, config: entry.before.config
            )
            XCTAssertEqual(RankingFixtures.RecordedConfig(config), entry.after, entry.name)
            XCTAssertEqual(FlowchartPolicy.isTinyGraphLayout(graph), entry.tiny, entry.name)
        }
    }

    private struct MeasuredCase: Decodable {
        var name: String
        var graph: RankingFixtures.RecordedGraph
        var fontSize: Float
        var nodes: [RankingFixtures.RecordedNode]
        var before: RankingFixtures.RecordedConfig
        var after: RankingFixtures.RecordedConfig
    }

    func testMeasuredSettingsMatchTheRustRenderer() throws {
        let cases = try RankingFixtures.cases(MeasuredCase.self, "measured-policies")
        XCTAssertGreaterThan(cases.count, 70)
        for entry in cases {
            var theme = Theme.modern
            theme.fontSize = entry.fontSize
            var config = entry.before.config
            FlowchartPolicy.applyMeasuredSpacingHeuristics(
                try entry.graph.graph(), theme: theme, config: &config,
                nodes: RankingFixtures.nodes(entry.nodes)
            )
            XCTAssertEqual(RankingFixtures.RecordedConfig(config), entry.after, entry.name)
        }
    }
}
