// SharedLabelTests.swift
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

/// A label that one statement gives to many edges, as in `A & B -->|text| C & D`.
final class SharedLabelTests: XCTestCase {

    private func source(ends: Int, labelLength: Int) -> String {
        func names(_ letter: String) -> String {
            (0..<ends).map { "\(letter)\($0)" }.joined(separator: " & ")
        }
        let label = String(repeating: "x", count: labelLength)
        return "flowchart LR\n\(names("a")) -->|\(label)| \(names("b"))"
    }

    func testLongLabelOfManyEdgesIsTooLarge() {
        XCTAssertThrowsError(try MermaidParser.parse(source(ends: 200, labelLength: 10_000))) {
            XCTAssertEqual($0 as? MermaidError, .tooLarge)
        }
    }

    /// Of 400 labels the first one is that of the source, which the size of the source
    /// limits. The other 399 are copies, and count together with the 400 edges.
    func testEdgesAndCopiesOfTheirLabelCount() throws {
        XCTAssertEqual(399 * 656 + 400, FlowchartParser.maxExpansion)
        XCTAssertEqual(try MermaidParser.parse(source(ends: 20, labelLength: 656)).graph.edges.count, 400)
        XCTAssertThrowsError(try MermaidParser.parse(source(ends: 20, labelLength: 657))) {
            XCTAssertEqual($0 as? MermaidError, .tooLarge)
        }
    }

    /// Looking at the labels ends when nobody waits for the diagram any more.
    func testSpacingForLabelsStopsWhenCancelled() async {
        let label = String(repeating: "é", count: 20_000)
        var graph = Graph()
        for id in ["a", "b"] { graph.ensureNode(id) }
        var edge = RankingFixtures.edge("a", "b")
        edge.label = label
        graph.edges = Array(repeating: edge, count: 2_000)
        let share = await ProcessorTime.shareWhenCancelled { [graph] in
            var config = LayoutConfig()
            FlowchartPolicy.applyMeasuredSpacingHeuristics(
                graph, theme: .modern, config: &config, nodes: SortedMap()
            )
        }
        XCTAssertLessThan(share, 0.2)
    }
}
