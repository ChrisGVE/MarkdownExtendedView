// EdgeEndsTests.swift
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

/// Where an edge touches a subgraph that it starts or ends at.
final class EdgeEndsTests: XCTestCase {
    private let subgraph = SubgraphLayout(
        label: "Cluster", labelBlock: TextBlock(lines: ["Cluster"], width: 40, height: 12),
        nodes: ["A", "B"], x: 10, y: 20, width: 100, height: 60, style: NodeStyle(), icon: nil
    )

    /// The corner of the box at which the edge touches `subgraph`.
    private func corner(direction: Direction, isFrom: Bool) -> [Float] {
        let anchor = RankingFixtures.node("anchor", width: 10, height: 10)
        let end = EdgeEnds.anchorLayoutForEdge(
            anchor, subgraph: subgraph, direction: direction, isFrom: isFrom
        )
        return [end.x, end.y]
    }

    func testEdgeLeavesAtTheLastSideInTheDirectionOfTheDiagram() {
        XCTAssertEqual(corner(direction: .leftRight, isFrom: true), [108, 49])
        XCTAssertEqual(corner(direction: .topDown, isFrom: true), [59, 78])
    }

    func testEdgeArrivesAtTheFirstSideInTheDirectionOfTheDiagram() {
        XCTAssertEqual(corner(direction: .leftRight, isFrom: false), [10, 49])
        XCTAssertEqual(corner(direction: .topDown, isFrom: false), [59, 20])
    }
}
