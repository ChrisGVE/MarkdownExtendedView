// MermaidParserTests.swift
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

final class MermaidParserTests: XCTestCase {

    private func error(of source: String) -> MermaidError? {
        do {
            _ = try MermaidParser.parse(source)
            return nil
        } catch {
            return error as? MermaidError
        }
    }

    // MARK: Kinds

    func testKindOfEveryHeader() {
        let kinds: [(String, DiagramKind)] = [
            ("sequenceDiagram", .sequence), ("classDiagram", .class), ("classDiagram-v2", .class),
            ("stateDiagram", .state), ("stateDiagram-v2", .state), ("erDiagram", .er),
            ("pie showData", .pie), ("pie", .pie), ("mindmap", .mindmap), ("journey", .journey),
            ("timeline", .timeline), ("gantt", .gantt), ("gitGraph", .gitGraph),
            ("gitGraph LR:", .gitGraph), ("quadrantChart", .quadrant), ("xychart-beta", .xyChart),
            ("flowchart LR", .flowchart), ("flowchart-elk TD", .flowchart), ("graph TD", .flowchart),
            ("GRAPH", .flowchart), ("graph;", .flowchart), ("A --> B", .flowchart),
            ("requirementDiagram", .requirement), ("C4Context", .c4), ("C4Component", .c4),
            ("C4Dynamic", .c4), ("sankey-beta", .sankey), ("zenuml", .zenUML), ("block-beta", .block),
            ("packet-beta", .packet), ("kanban", .kanban), ("architecture-beta", .architecture),
            ("radar-beta", .radar), ("treemap-beta", .treemap),
        ]
        for (header, kind) in kinds {
            let source = "---\ntitle: pie\n---\n%% graph\n\n  \(header) %% note\r\nx"
            XCTAssertEqual(DiagramKindDetector.kind(of: ScalarText(source)), kind, header)
        }
        XCTAssertEqual(Set(kinds.map(\.1)), Set(DiagramKind.allCases))
    }

    func testKeywordInsideLongerWordIsNoHeader() {
        for header in [
            "piece of text", "graphite LR", "flowchartish LR", "classDiagramExtra",
            "sequenceDiagramExtra", "stateDiagramExtra", "erDiagramExtra", "quadrantChartExtra",
            "blockbuster", "c4not", "notMermaid", "A(x-->y)",
        ] {
            XCTAssertNil(DiagramKindDetector.kind(of: ScalarText("\(header)\nA-->B")), header)
        }
    }

    // MARK: Kinds without a parser

    func testKindsWithoutParserAreUnsupported() {
        XCTAssertEqual(error(of: "classDiagram\nA <|-- B"), .unsupported(.class))
        XCTAssertEqual(error(of: "mindmap\n  root"), .unsupported(.mindmap))
        XCTAssertEqual(error(of: "sankey-beta\na,b,1"), .unsupported(.sankey))
        XCTAssertEqual(error(of: "just text"), .unsupported(nil))
        XCTAssertEqual(error(of: ""), .unsupported(nil))
    }

    func testMistakesAreReportedOnlyForKindsToBeDrawn() {
        XCTAssertEqual(error(of: "kanban\nend"), .unsupported(.kanban))
        XCTAssertEqual(
            error(of: "pie\nend"),
            .parse(.unexpectedToken(line: 2, col: 1, found: "end", expected: "matching subgraph"))
        )
    }

    func testFixturesHaveTheExpectedKind() throws {
        let kinds: [String: DiagramKind] = [
            "class": .class, "er": .er, "flowchart": .flowchart, "gantt": .gantt,
            "gitgraph": .gitGraph, "journey": .journey, "mindmap": .mindmap, "pie": .pie,
            "quadrant": .quadrant, "sequence": .sequence, "state": .state, "timeline": .timeline,
            "xychart": .xyChart,
        ]
        let sources = try ParserFixtures.sources()
        XCTAssertEqual(sources.count, 29)
        for (name, source) in sources {
            let folder = String(name.prefix { $0 != "/" })
            XCTAssertEqual(DiagramKindDetector.kind(of: ScalarText(source)), kinds[folder], name)
        }
    }

    // MARK: Errors and settings

    func testSyntaxErrorNamesTheFirstLine() {
        XCTAssertEqual(
            error(of: "\n  flowchart LR  \nA-->"),
            .parse(.unexpectedToken(
                line: 1, col: 1, found: "flowchart LR",
                expected: "invalid flowchart edge syntax: A-->"
            ))
        )
    }

    func testSettings() throws {
        let source = "%%{init: {'themeVariables': {'primaryColor': '#fff'}}}%%\nflowchart LR\nA-->B"
        XCTAssertEqual(
            try MermaidParser.parse(source).settings,
            .object(["themeVariables": .object(["primaryColor": .string("#fff")])])
        )
        XCTAssertNil(try MermaidParser.parse("flowchart LR").settings)
    }

    func testBrokenSettingsAreAnError() {
        let source = ScalarText("%%{init: {invalid json}}%%\nflowchart LR\nA-->B")
        XCTAssertThrowsError(try MermaidParser.parseUnchecked(source)) {
            XCTAssertEqual(
                ($0 as? MermaidSyntaxError)?.message,
                "invalid Mermaid init directive: could not parse JSON/JSON5 config"
            )
        }
    }
}
