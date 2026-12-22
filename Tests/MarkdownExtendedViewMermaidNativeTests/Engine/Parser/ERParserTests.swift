// ERParserTests.swift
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

/// The entity-relationship test of the Rust renderer's parser, with its expected
/// values, and the rules that are easy to break.
final class ERParserTests: XCTestCase {

    private func graph(_ statements: String) throws -> Graph {
        try MermaidParser.parse("erDiagram\n\(statements)").graph
    }

    func testBasicDiagram() throws {
        let graph = try graph(
            "CUSTOMER ||--o{ ORDER : places\nCUSTOMER {\nstring id\nstring name\n}"
        )
        XCTAssertEqual(graph.kind, .er)
        XCTAssertEqual(graph.nodes.map(\.key), ["CUSTOMER", "ORDER"])
        XCTAssertEqual(graph.nodes.map(\.value.shape), [.roundRect, .roundRect])
        XCTAssertEqual(graph.nodes["CUSTOMER"]?.label, "CUSTOMER\n---\nstring id\nstring name")
        XCTAssertEqual(graph.edges, [Edge(
            from: "CUSTOMER", to: "ORDER", label: "places",
            directed: false, arrowStart: false, arrowEnd: false,
            startDecoration: .crowsFootOne, endDecoration: .crowsFootZeroMany, style: .solid
        )])
    }

    func testCardinalities() throws {
        let graph = try graph("A |o--|{ B\nA }|..o| B\nA }o--|| B\nA -- B")
        XCTAssertEqual(graph.edges.map(\.startDecoration), [
            .crowsFootZeroOne, .crowsFootMany, .crowsFootZeroMany, nil,
        ])
        XCTAssertEqual(graph.edges.map(\.endDecoration), [
            .crowsFootMany, .crowsFootZeroOne, .crowsFootOne, nil,
        ])
        XCTAssertEqual(graph.edges.map(\.style), [.solid, .dotted, .solid, .solid])
    }

    func testAttributesKeepKeysAndComments() throws {
        let graph = try graph("CAR { string reg PK \"the plate\" }\nCAR {\nint id FK, UK\n} x\nTAXI")
        XCTAssertEqual(
            graph.nodes["CAR"]?.label, "CAR\n---\nstring reg PK \"the plate\"\nint id FK, UK"
        )
        XCTAssertEqual(graph.nodes["TAXI"]?.label, "TAXI")
    }
}
