// DiagramModelTests.swift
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

/// The expected values come from the Rust renderer, given the same calls.
final class DiagramModelTests: XCTestCase {

    func testANewGraphIsAnEmptyTopDownFlowchart() {
        let graph = Graph()
        XCTAssertEqual(graph.kind, .flowchart)
        XCTAssertEqual(graph.direction, .topDown)
        XCTAssertTrue(graph.nodes.isEmpty)
    }

    func testEnsureNodeAddsThenUpdates() {
        var graph = Graph()
        graph.ensureNode("B")
        graph.ensureNode("A", label: "Alpha", shape: .diamond)
        graph.ensureNode("B", label: "Beta")
        graph.ensureNode("A", shape: .circle)

        XCTAssertEqual(graph.nodes.values, [
            Node(id: "A", label: "Alpha", shape: .circle),
            Node(id: "B", label: "Beta", shape: .rectangle),
        ])
        XCTAssertEqual(graph.nodeOrder, ["B": 0, "A": 1])
    }

    func testDirectionTokens() {
        let expected: [(String, Direction?, Direction?)] = [
            ("TD", .topDown, .topDown),
            ("tb", .topDown, nil),
            ("Bt", .bottomTop, nil),
            ("lr", .leftRight, .leftRight),
            ("RL", .rightLeft, nil),
            ("LRR", nil, nil),
            ("", nil, nil),
            (" TD", nil, nil),
        ]
        for (token, flowchart, timeline) in expected {
            XCTAssertEqual(Direction(token: token), flowchart, token)
            XCTAssertEqual(Direction(timelineToken: token), timeline, token)
        }
    }

    func testQuadrantLabelsAreOrderedByNumber() {
        let labels = QuadrantLabels(topRight: "1", topLeft: "2", bottomLeft: "3", bottomRight: nil)
        XCTAssertEqual(labels.inOrder, ["1", "2", "3", nil])
    }

    func testASCIICaseLeavesOtherCharactersAlone() {
        XCTAssertEqual("aZ-é ß流".asciiUppercased(), "AZ-é ß流")
        XCTAssertEqual("aZ-É İ流".asciiLowercased(), "az-É İ流")
    }
}
