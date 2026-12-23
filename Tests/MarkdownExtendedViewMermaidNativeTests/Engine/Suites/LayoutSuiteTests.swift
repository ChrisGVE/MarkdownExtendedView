// LayoutSuiteTests.swift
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

/// The layout suite of the Rust renderer, for the kinds that are laid out as graphs.
///
/// `FixtureLayoutTests` makes the checks of its test of all fixtures.
final class LayoutSuiteTests: XCTestCase {

    func testLabelsOfOppositeEdgesDoNotOverlap() throws {
        let layout = try RepositoryDiagrams.layout(of: """
            flowchart TD
                dep1 -->|subs| link1
                link1 -->|sub| sub1
                sub1 -->|deps| link1
                link1 -->|dep| dep1

                link1 -->|nextSub| link2
                link2 -->|prevSub| link1

                link2 -->|sub| sub2
                sub2 -->|deps| link2
            """)
        LayoutChecks.assertWellFormed(layout, "opposite edges")
        XCTAssertEqual(layout.edges.compactMap(LayoutChecks.labelRect).count, 8)
        LayoutChecks.assertLabelsAreApart(layout, "opposite edges")
    }

    func testLongLabelsOfParallelEdgesStayInsideAndDoNotOverlap() throws {
        let layout = try RepositoryDiagrams.layout(of: """
            flowchart LR
              A[Short] -->|this is a very long parallel edge label number one| B[Other]
              A -->|this is a very long parallel edge label number two| B
              A -->|this is a very long parallel edge label number three| B
            """)
        let labels = layout.edges.compactMap(LayoutChecks.labelRect)
        XCTAssertEqual(labels.count, 3)
        for label in labels {
            XCTAssertTrue(LayoutChecks.isInside(label, layout), "\(label)")
        }
        LayoutChecks.assertLabelsAreApart(layout, "parallel edges")
    }

    func testLongEdgeLabelsKeepSubgraphsApart() throws {
        let name = "benches/flowchart_long_edge_labels"
        let layout = try RepositoryDiagrams.layout(name)
        LayoutChecks.assertFlowchartPartsAreApart(layout, name)
        try LayoutChecks.assertDrawable(layout, name)
    }

    /// An edge that leads back up leaves and enters at the left side, and runs outside.
    func testEdgeBackUpRunsAlongTheLeftSide() throws {
        let layout = try RepositoryDiagrams.layout(of: """
            flowchart TD
              Start([Start]) --> Input[/Read Input/]
              Input --> Check{Valid?}
              Check -->|Yes| Process[Process Data]
              Check -->|No| Error[Show Error]
              Error --> Input
              Process --> Save[(Save to DB)]
              Save --> Done([End])
            """)
        LayoutChecks.assertWellFormed(layout, "edge back up")
        let error = try layout.node("Error")
        let input = try layout.node("Input")
        let points = try layout.edge("Error", "Input").points
        guard points.count >= 4 else { return XCTFail("no lane outside: \(points)") }
        XCTAssertTrue(
            zip(points, points.dropFirst()).allSatisfy {
                abs($1.x - $0.x) <= 1e-3 || abs($1.y - $0.y) <= 1e-3
            }, "a segment is slanted: \(points)"
        )
        let (first, second) = (points[0], points[1])
        let (beforeLast, last) = (points[points.count - 2], points[points.count - 1])
        XCTAssertEqual(first.x, error.x, accuracy: 1)
        XCTAssertLessThan(second.x, first.x - 1)
        XCTAssertEqual(second.y, first.y, accuracy: 1)
        XCTAssertLessThan(second.x, error.x)
        XCTAssertLessThan(beforeLast.x, input.x)
        XCTAssertLessThan(last.x, input.x + input.width * 0.35)
        XCTAssertLessThan(beforeLast.x, last.x)
        XCTAssertEqual(beforeLast.y, last.y, accuracy: 1)
    }
}

/// In a class of its own, because the diagram takes seconds in a debug build.
final class LabelCollisionLayoutTests: XCTestCase {

    func testEdgesGoAroundTheNodesTheyDoNotConnect() throws {
        let name = "benches/flowchart_label_collision"
        let layout = try RepositoryDiagrams.layout(name)
        for edge in layout.edges {
            for node in layout.nodes.values
            where node.id != edge.from && node.id != edge.to && !node.hidden {
                XCTAssertFalse(
                    LayoutChecks.crosses(edge.points, LayoutChecks.rect(of: node)),
                    "\(edge.from)->\(edge.to) crosses \(node.id)"
                )
            }
        }
        try LayoutChecks.assertDrawable(layout, name)
    }
}
