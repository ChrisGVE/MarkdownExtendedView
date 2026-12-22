// PreprocessorTests.swift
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

final class PreprocessorTests: XCTestCase {

    private func trimmed(_ source: String) throws -> [String] {
        try Preprocessor.trimmedLines(of: ScalarText(source)).lines.map(\.string)
    }

    private func indented(_ source: String) throws -> [String] {
        try Preprocessor.indentedLines(of: ScalarText(source)).lines.map(\.string)
    }

    func testFrontMatterIsRemovedAndIndentationKept() throws {
        let source = "---\ntitle: Roadmap\ndisplayMode: compact\n---\nmindmap\n  root\n    child"
        XCTAssertEqual(try indented(source), ["mindmap", "  root", "    child"])
        XCTAssertEqual(try trimmed(source), ["mindmap", "root", "child"])
        XCTAssertNil(try Preprocessor.indentedLines(of: ScalarText(source)).settings)
    }

    func testBlankLinesCommentsAndLineEnds() throws {
        let source = "\r\n  a %% note\r\n%% gone\r\n\t\u{00A0}\r\n  b  \r\n %%x"
        XCTAssertEqual(try trimmed(source), ["a", "b"])
        XCTAssertEqual(try indented(source), ["  a", "  b"])
    }

    func testCommentMarkInsideQuotesStays() {
        for (line, expected) in [
            ("A[\"50%% off\"] %% c", "A[\"50%% off\"] "), ("A['x%%y']", "A['x%%y']"),
            ("A%B", "A%B"), ("it's %% kept", "it's %% kept"), ("%%", ""), ("a%", "a%"),
        ] {
            XCTAssertEqual(Preprocessor.removingComment(from: ScalarText(line)).string, expected)
        }
    }

    func testLastDirectiveWins() throws {
        let source = ScalarText("%%{init: {a: 1}}%%\npie\n  %%{init: {b: 2}}%% tail\n")
        let result = try Preprocessor.trimmedLines(of: source)
        XCTAssertEqual(result.lines.map(\.string), ["pie"])
        XCTAssertEqual(result.settings, .object(["b": .number(2)]))
    }

    func testStatements() {
        for (line, expected) in [
            ("a;b ; c", ["a", "b", "c"]), (";;a;", ["a"]), ("A[x;y];B", ["A[x;y]", "B"]),
            ("A[\"x;\";b", ["A[\"x;\";b"]), ("A\\;b;c", ["A\\;b", "c"]), ("'a;b';c", ["'a;b'", "c"]),
            ("a];b", ["a]", "b"]), ("", []),
        ] {
            XCTAssertEqual(Preprocessor.statements(in: ScalarText(line)).map(\.string), expected, line)
        }
    }
}
