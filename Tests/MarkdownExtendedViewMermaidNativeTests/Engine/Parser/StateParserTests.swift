// StateParserTests.swift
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

/// The state diagram tests of the Rust renderer's parser, with their expected
/// values, and the rules that are easy to break.
final class StateParserTests: XCTestCase {

    private func graph(_ statements: String) throws -> Graph {
        try MermaidParser.parse("stateDiagram-v2\n\(statements)").graph
    }

    // MARK: States

    func testBasicDiagram() throws {
        let graph = try graph(
            "[*] --> Idle\nIdle --> Active : start\nstate \"Waiting\" as Wait\nWait --> Active"
        )
        XCTAssertEqual(graph.kind, .state)
        XCTAssertEqual(graph.nodes.map(\.key), ["Active", "Idle", "Wait", "__start_root__"])
        XCTAssertEqual(graph.nodes["Wait"]?.label, "Waiting")
        XCTAssertEqual(graph.edges.map(\.label), [nil, "start", nil])
        XCTAssertEqual(graph.nodes["__start_root__"]?.shape, .circle)
        XCTAssertEqual(graph.nodes["__start_root__"]?.label, "")
    }

    func testDescriptions() throws {
        XCTAssertEqual(
            try graph("state Idle : Waiting\nIdle --> Done").nodes["Idle"]?.label, "Idle\n---\nWaiting"
        )
        let graph = try graph("""
            CLOSED --> OPEN : fail
            CLOSED : All DB calls pass through
            CLOSED : Counting consecutive failures
            """)
        XCTAssertEqual(
            graph.nodes["CLOSED"]?.label,
            "CLOSED\n---\nAll DB calls pass through\nCounting consecutive failures"
        )
    }

    func testStereotypes() throws {
        XCTAssertEqual(
            try graph("state Decide <<choice>>\n[*] --> Decide").nodes["Decide"]?.shape, .diamond
        )
        let fork = try graph("state Fork <<fork>>\n[*] --> Fork").nodes["Fork"]
        XCTAssertEqual(fork?.shape, .forkJoin)
        XCTAssertEqual(fork?.label, "")
    }

    func testClasses() throws {
        let graph = try graph("classDef hot fill:#f00\nstate Idle:::hot\nclass Idle,B x,y")
        XCTAssertEqual(graph.classDefs, ["hot": NodeStyle(fill: "#f00")])
        XCTAssertEqual(graph.nodeClasses, ["Idle": ["hot", "x", "y"], "B": ["x", "y"]])
        XCTAssertEqual(graph.nodes.map(\.key), ["Idle"])
    }

    func testNote() throws {
        let graph = try graph("state Idle\nnote right of Idle: waiting")
        XCTAssertEqual(
            graph.stateNotes, [StateNote(position: .rightOf, target: "Idle", label: "waiting")]
        )
    }

    // MARK: Composite states

    func testCompositeState() throws {
        let graph = try graph(
            "state \"The outer\" as A {\nx --> y\nstate B {\n[*] --> x\n}\n}\nA --> z"
        )
        XCTAssertEqual(graph.subgraphs.map(\.id), ["A", "B"])
        XCTAssertEqual(graph.subgraphs.map(\.label), ["The outer", "B"])
        XCTAssertEqual(graph.subgraphs.map(\.nodes), [["x", "y", "__start_B__"], ["__start_B__", "x"]])
        XCTAssertEqual(graph.nodes["A"]?.label, "The outer")
    }

    func testCompositeStateOnOneLine() throws {
        let graph = try graph("state A { state B { x --> y } y --> z }\np --> q")
        XCTAssertEqual(graph.subgraphs.map(\.id), ["A", "B"])
        // The first `}` closes B. What follows it on the line is one statement, and
        // its `}` does not close A.
        XCTAssertEqual(graph.edges.map(\.from), ["x", "y", "p"])
        XCTAssertEqual(graph.edges.map(\.to), ["y", "z }", "q"])
        XCTAssertEqual(graph.subgraphs.map(\.nodes), [["x", "y", "z }", "p", "q"], ["x", "y"]])
    }

    func testRegionsBecomeInvisibleSubgraphs() throws {
        let graph = try graph("state A {\na --> b\n--\nc --> a\n--\n}\nstate B {\nd --> e\n--\n}")
        XCTAssertEqual(graph.subgraphs.map(\.id), ["A", "__region_0__", "__region_1__", "B"])
        XCTAssertEqual(graph.subgraphs.map(\.nodes), [["a", "b", "c"], ["a", "b"], ["c"], ["d", "e"]])
        let invisible = NodeStyle(fill: "none", stroke: "none", strokeWidth: 0)
        XCTAssertEqual(graph.subgraphStyles, ["__region_0__": invisible, "__region_1__": invisible])
    }

    func testSeveralStartsInCompositeStateFork() throws {
        let graph = try graph("[*] --> A\n[*] --> B\nstate A {\n[*] --> x\n[*] --> y\ny --> [*]\n}")
        XCTAssertEqual(graph.nodes["__start_root__"]?.shape, .circle)
        XCTAssertEqual(graph.nodes["__start_A__"]?.shape, .forkJoin)
        XCTAssertEqual(graph.nodes["__end_A__"]?.shape, .doubleCircle)
    }
}
