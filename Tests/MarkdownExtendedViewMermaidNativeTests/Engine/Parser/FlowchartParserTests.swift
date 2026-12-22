// FlowchartParserTests.swift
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

/// The flowchart tests of the Rust renderer's parser, with their expected values.
final class FlowchartParserTests: XCTestCase {

    private func graph(_ source: String) throws -> Graph {
        try MermaidParser.parseUnchecked(ScalarText(source)).graph
    }

    // MARK: Nodes and edges

    func testSimpleFlowchart() throws {
        let graph = try graph("flowchart lr\nA[Start] -->|go| B(End)")
        XCTAssertEqual(graph.nodes.count, 2)
        XCTAssertEqual(graph.edges.map(\.label), ["go"])
        XCTAssertEqual(graph.direction, .leftRight)
        XCTAssertEqual(graph.nodes["B"]?.shape, .roundRect)
    }

    func testHeaderMayBeMissing() throws {
        let graph = try graph("A --> B")
        XCTAssertEqual(graph.kind, .flowchart)
        XCTAssertEqual(graph.edges.count, 1)
    }

    func testBrokenEdgesAreErrors() {
        for source in ["flowchart LR\nA-->\n", "flowchart LR\n-->B\n"] {
            XCTAssertThrowsError(try graph(source)) { XCTAssertTrue($0 is MermaidSyntaxError) }
        }
    }

    func testAmpersandInLabelDoesNotSplit() throws {
        let graph = try graph("flowchart LR\nA[\"reads artifacts & computes deps\"] --> B")
        XCTAssertEqual(graph.nodes.map(\.key), ["A", "B"])
        XCTAssertEqual(graph.edges.count, 1)
        XCTAssertEqual(graph.nodes["A"]?.label, "reads artifacts & computes deps")
    }

    func testParallelEdgesWithAmpersandInLabel() throws {
        let graph = try graph("flowchart LR\nA[\"foo & bar\"] & B --> C")
        XCTAssertEqual(graph.edges.map(\.from), ["A", "B"])
        XCTAssertEqual(graph.nodes.count, 3)
        XCTAssertEqual(graph.nodes["A"]?.label, "foo & bar")
    }

    func testSeveralTargets() throws {
        XCTAssertEqual(try graph("flowchart LR\nA --> B & C").edges.map(\.to), ["B", "C"])
    }

    func testNodeIdWithDot() throws {
        let graph = try graph("flowchart LR\nsvc.api[Service] --> db.main[(DB)]")
        XCTAssertEqual(graph.nodes.map(\.key), ["db.main", "svc.api"])
    }

    func testEmojiInLabels() throws {
        let graph = try graph("""
        flowchart LR
            YT -->|"Streams audio"| Speaker["🔊"]
            A["🎵 Music"] --> B["🔈 Sound"]
        """)
        XCTAssertEqual(graph.nodes.map(\.key), ["A", "B", "Speaker", "YT"])
        XCTAssertEqual(graph.nodes["Speaker"]?.label, "🔊")
        XCTAssertEqual(graph.edges.count, 2)
    }

    func testSemicolonsSeparateStatements() throws {
        XCTAssertEqual(try graph("flowchart LR; A --> B; B --> C").edges.count, 2)
    }

    func testInlineCommentsAreRemoved() throws {
        XCTAssertEqual(try graph("flowchart LR\nA-->B %% comment\nB-->C").edges.count, 2)
    }

    // MARK: Edge labels and looks

    func testInlineEdgeLabels() throws {
        let graph = try graph("""
        flowchart LR
        A -- needs review --> B
        C --|ship it|--> D
        E[Node 1] -- "Some text" --> F[Node 2]
        """)
        XCTAssertEqual(graph.edges.map(\.label), ["needs review", "ship it", "Some text"])
    }

    func testDottedEdgeLabelsWithoutSpaces() throws {
        let graph = try graph("flowchart LR\nN01 -.audit.-> N16\nsvc.api -.db-sync.-> db.main")
        XCTAssertEqual(graph.edges.map(\.label), ["audit", "db-sync"])
        XCTAssertEqual(graph.edges.map(\.style), [.dotted, .dotted])
        XCTAssertEqual(graph.edges.map(\.arrowEnd), [true, true])
        XCTAssertEqual(graph.nodes.map(\.key), ["N01", "N16", "db.main", "svc.api"])
    }

    func testHyphenInPipeLabelMakesNoNodes() throws {
        let graph = try graph("flowchart LR\nC3 -->|high-risk order| D2")
        XCTAssertEqual(graph.edges.map(\.label), ["high-risk order"])
        XCTAssertEqual(graph.nodes.map(\.key), ["C3", "D2"])
    }

    func testPipeLabelAfterDecoration() throws {
        let cross = try graph("graph TD;A--x|text including URL space|B;")
        XCTAssertEqual(cross.edges.map(\.label), ["text including URL space"])
        XCTAssertEqual(cross.edges.map(\.endDecoration), [.cross])
        XCTAssertEqual(cross.nodes.map(\.key), ["A", "B"])

        let circle = try graph("graph TD;A--o|text space|B;")
        XCTAssertEqual(circle.edges.map(\.label), ["text space"])
        XCTAssertEqual(circle.edges.map(\.endDecoration), [.circle])
        XCTAssertEqual(circle.nodes.map(\.key), ["A", "B"])
    }

    func testDecorationsAtBothEnds() throws {
        let edges = try graph("flowchart LR\nA o--o B\nC x--> D").edges
        XCTAssertEqual(edges.map(\.startDecoration), [.circle, .cross])
        XCTAssertEqual(edges.map(\.endDecoration), [.circle, nil])
        XCTAssertEqual(edges.map(\.arrowEnd), [false, true])
    }

    func testEdgeStyles() throws {
        let graph = try graph("""
        flowchart LR
        A -.-> B
        C ==> D
        E <--> F
        G --- H
        linkStyle 0 stroke:#0ff,stroke-width:2,color:#f00
        """)
        XCTAssertEqual(graph.edges.map(\.style), [.dotted, .thick, .solid, .solid])
        XCTAssertEqual(graph.edges.map(\.arrowStart), [false, false, true, false])
        XCTAssertEqual(graph.edges.map(\.directed), [true, true, true, false])
        XCTAssertEqual(graph.edgeStyles[0]?.labelColor, "#f00")
        XCTAssertEqual(graph.edgeStyles[0]?.strokeWidth, 2)
    }

    // MARK: Subgraphs

    func testSubgraphWithTitle() throws {
        let subgraphs = try graph("flowchart TD\nsubgraph Group[\"My Group\"]\nA --> B\nend").subgraphs
        XCTAssertEqual(subgraphs.map(\.label), ["My Group"])
        XCTAssertEqual(subgraphs.map(\.nodes), [["A", "B"]])
    }

    func testNodesBelongToEverySubgraphAround() throws {
        let subgraphs = try graph("""
        flowchart LR
        subgraph Outer
          subgraph Inner
            A --> B
          end
        end
        """).subgraphs
        XCTAssertEqual(subgraphs.map(\.label), ["Outer", "Inner"])
        XCTAssertEqual(subgraphs.map(\.nodes), [["A", "B"], ["A", "B"]])
    }

    func testSubgraphStyles() throws {
        let graph = try graph("""
        flowchart LR
        classDef hot fill:#f00,stroke:#0f0
        subgraph SG[Group]:::hot
        A --> B
        end
        class SG hot
        style SG fill:#faf,stroke:#111
        """)
        XCTAssertEqual(graph.subgraphStyles["SG"]?.fill, "#faf")
        XCTAssertEqual(graph.subgraphStyles["SG"]?.stroke, "#111")
        XCTAssertEqual(graph.subgraphClasses["SG"], ["hot", "hot"])
    }

    // MARK: Styles and links

    func testClassesAndStyles() throws {
        let graph = try graph("""
        flowchart LR
        classDef hot fill:#f00,stroke:#000,color:#fff,stroke-width:2
        A[One]
        class A hot,cold
        style A,B fill:#0f0,stroke:#00f,stroke-width:3,color:#111
        A --> B
        linkStyle 0 1 stroke:#0ff,stroke-width:4,stroke-dasharray:5 5
        """)
        XCTAssertEqual(graph.classDefs["hot"]?.textColor, "#fff")
        XCTAssertEqual(graph.nodeClasses["A"], ["hot", "cold"])
        XCTAssertEqual(graph.nodeStyles["A"]?.strokeWidth, 3)
        XCTAssertEqual(graph.nodeStyles["B"]?.fill, "#0f0")
        XCTAssertEqual(graph.edgeStyles[0]?.stroke, "#0ff")
        XCTAssertEqual(graph.edgeStyles[1]?.dasharray, "5 5")
    }

    func testInlineClassAndDefaultLinkStyle() throws {
        let graph = try graph("""
        flowchart LR
        A[Alpha]:::hot --> B
        B --> C
        linkStyle default stroke:#0ff,stroke-width:3
        linkStyle 1 stroke:#00f
        """)
        XCTAssertEqual(graph.nodeClasses["A"], ["hot"])
        XCTAssertEqual(graph.edgeStyleDefault?.strokeWidth, 3)
        XCTAssertEqual(graph.edgeStyles[1]?.stroke, "#00f")
    }

    func testClickAddsLinkOnly() throws {
        let graph = try graph("flowchart LR\nA-->B\nclick A \"https://example.com\"")
        XCTAssertEqual(graph.nodes.count, 2)
        XCTAssertEqual(graph.nodeLinks["A"], NodeLink(url: "https://example.com"))
    }

    // MARK: Limits

    func testMultiplyingStatementsAreBounded() {
        let many = Array(repeating: "A", count: 600).joined(separator: "&")
        let nested = String(repeating: "subgraph s\n", count: 600)
            + (0..<600).map { "n\($0)\n" }.joined()
        let classes = "class \(many.replacingOccurrences(of: "&", with: ",")) "
            + Array(repeating: "x", count: 600).joined(separator: ",")
        for body in ["\(many) --> \(many)", nested, classes] {
            XCTAssertThrowsError(try graph("flowchart LR\n\(body)")) {
                XCTAssertEqual($0 as? MermaidError, .tooLarge)
            }
        }
    }

    /// The Rust renderer panics here, which its callers see as an internal error.
    func testLoneSlashInBracketsIsAnInternalFailure() {
        for source in ["flowchart LR\nA[/]", "flowchart LR\nA[\\] --> B"] {
            XCTAssertThrowsError(try MermaidParser.parse(source)) {
                guard case MermaidError.internalFailure = $0 else {
                    return XCTFail("unexpected error \($0)")
                }
            }
        }
    }
}
