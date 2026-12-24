// UnfinishedDirectiveTests.swift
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

final class UnfinishedDirectiveTests: XCTestCase {

    /// A directive has to stand on one line. Otherwise its second line is taken for the
    /// header, and the kind of the diagram is not recognised.
    func testDirectiveOverSeveralLinesIsNamedAsTheMistake() {
        let source = "\n %%{init: {\n  \"theme\": \"base\"\n}}%%\nflowchart TD\nA-->B"
        XCTAssertThrowsError(try MermaidParser.parse(source)) {
            XCTAssertEqual($0 as? MermaidError, .parse(.invalidDirective(
                line: 2, col: 2, directive: "unknown", reason: "missing closing '}%%' fence"
            )))
        }
    }

    func testLinesOfFrontMatterCount() {
        let source = "---\ntitle: Trip\n---\n%%{init: {\n}}%%\nflowchart TD\nA-->B"
        XCTAssertThrowsError(try MermaidParser.parse(source)) {
            XCTAssertEqual($0 as? MermaidError, .parse(.invalidDirective(
                line: 4, col: 1, directive: "unknown", reason: "missing closing '}%%' fence"
            )))
        }
    }

    /// A directive below the first line of the diagram does not hide its header.
    func testUnknownKindIsStillUnsupported() {
        let sources = [
            "", "just text\nend", "%%{init: {}}%%\nnothing\nsubgraph a", "%% {\nx",
            "flowcha{rt TD\n%%{init: {\nA-->B",
        ]
        for source in sources {
            XCTAssertThrowsError(try MermaidParser.parse(source)) {
                XCTAssertEqual($0 as? MermaidError, .unsupported(nil), source)
            }
        }
    }
}
