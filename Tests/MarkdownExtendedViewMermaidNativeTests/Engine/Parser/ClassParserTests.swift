// ClassParserTests.swift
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

/// The class diagram tests of the Rust renderer's parser, with their expected
/// values, and the rules that are easy to break.
final class ClassParserTests: XCTestCase {

    private func graph(_ statements: String) throws -> Graph {
        try MermaidParser.parseUnchecked(ScalarText("classDiagram\n\(statements)")).graph
    }

    private func label(_ id: String, in statements: String) throws -> String? {
        try graph(statements).nodes[id]?.label
    }

    func testClassDiagramsAreParsed() throws {
        let graph = try MermaidParser.parse("classDiagram LR\nA <|-- B").graph
        XCTAssertEqual(graph.kind, .class)
        XCTAssertEqual(graph.direction, .leftRight)
        XCTAssertEqual(graph.nodes.map(\.key), ["A", "B"])
        XCTAssertEqual(graph.nodes.map(\.value.shape), [.rectangle, .rectangle])
    }

    // MARK: Relations

    func testBasicDiagram() throws {
        let graph = try graph(
            "class Animal {\n+String name\n+eat()\n}\nclass Dog\nAnimal <|-- Dog : inherits"
        )
        XCTAssertEqual(graph.nodes.map(\.key), ["Animal", "Dog"])
        XCTAssertEqual(graph.edges.map(\.label), ["inherits"])
        XCTAssertEqual(graph.nodes["Animal"]?.label, "Animal\n---\n+String name\n---\n+eat()")
    }

    func testMultiplicity() throws {
        let edge = try XCTUnwrap(graph("Class01 \"1\" *-- \"many\" Class02 : contains").edges.first)
        XCTAssertEqual([edge.from, edge.to], ["Class01", "Class02"])
        XCTAssertEqual([edge.startLabel, edge.endLabel, edge.label], ["1", "many", "contains"])
        XCTAssertEqual(edge.startDecoration, .diamondFilled)
    }

    func testRelationLines() throws {
        let graph = try graph("A <|-- B\nA ..|> B\nA --o B\nA ..> B\nA <-- B\nA .. B")
        XCTAssertEqual(graph.edges.map(\.arrowStartKind), [
            .openTriangle, nil, nil, nil, .classDependency, nil,
        ])
        XCTAssertEqual(graph.edges.map(\.arrowEndKind), [
            nil, .openTriangle, nil, .classDependency, nil, nil,
        ])
        XCTAssertEqual(graph.edges.map(\.endDecoration), [nil, nil, .diamond, nil, nil, nil])
        XCTAssertEqual(graph.edges.map(\.directed), [true, true, false, true, true, false])
        XCTAssertEqual(graph.edges.map(\.style), [.solid, .dotted, .solid, .dotted, .solid, .dotted])
    }

    // MARK: Labels

    func testStereotypes() throws {
        XCTAssertEqual(
            try label("A", in: "class A {\n<<interface>>\n+doSomething()\n}"),
            "<<interface>>\nA\n---\n+doSomething()"
        )
        XCTAssertEqual(try label("B", in: "class B {\n<<abstract>>\n}"), "<<abstract>>\nB")
        XCTAssertEqual(
            try label("C", in: "class C {\n<<service>>\n+String name\n+getName()\n}"),
            "<<service>>\nC\n---\n+String name\n---\n+getName()"
        )
        XCTAssertEqual(
            try label("D", in: "class D {\n<<service>>\n<<singleton>>\n+getUser()\n}"),
            "<<service>>\n<<singleton>>\nD\n---\n+getUser()"
        )
    }

    func testReturnTypeFollowsColon() throws {
        XCTAssertEqual(
            try label("A", in: "class A { +a() int; +b(): int; +c() : int; +d() }"),
            "A\n---\n+a() : int\n+b() : int\n+c() : int\n+d()"
        )
    }

    func testMembersWithoutClassAreNotDrawn() throws {
        XCTAssertTrue(try graph("A : +x").nodes.isEmpty)
        XCTAssertEqual(try label("A", in: "A : +x\nclass \"The A\" as A"), "The A\n---\n+x")
    }
}
