// MermaidErrorTests.swift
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

final class MermaidErrorTests: XCTestCase {

    /// The messages are those of the Rust renderer, as printed by it.
    func testParseErrorMessagesAndLocations() {
        let cases: [(MermaidParseError, message: String, line: Int, col: Int?)] = [
            (.unknownParticipant(name: "Bob", line: 4, candidates: ["Rob"]),
             "unknown participant 'Bob' at line 4", 4, nil),
            (.unclosedSubgraph(openedAt: 7),
             "unclosed subgraph opened at line 7", 7, nil),
            (.unexpectedToken(line: 3, col: 5, found: "-->", expected: "node identifier"),
             "unexpected token '-->' at 3:5; expected node identifier", 3, 5),
            (.invalidDirective(line: 1, col: 2, directive: "init", reason: "JSON parse error: expected '}'"),
             "invalid directive 'init' at 1:2: JSON parse error: expected '}'", 1, 2),
        ]
        for (error, message, line, col) in cases {
            guard case let .parseError(actual, actualLine, actualCol) = MermaidError.parse(error).renderResult else {
                XCTFail("expected .parseError for \(error)")
                continue
            }
            XCTAssertEqual(actual, message)
            XCTAssertEqual(actualLine, line)
            XCTAssertEqual(actualCol, col)
        }
    }

    func testUnsupportedNamesTheKind() {
        guard case let .unsupported(type) = MermaidError.unsupported(.sankey).renderResult else {
            return XCTFail("expected .unsupported")
        }
        XCTAssertEqual(type, "sankey")
        guard case .unsupported(nil) = MermaidError.unsupported(nil).renderResult else {
            return XCTFail("expected .unsupported without a type")
        }
    }

    func testOtherFailuresAreRenderErrorsWithoutDetails() {
        let cases: [(MermaidError, String)] = [
            (.tooLarge, "diagram too large"),
            (.internalFailure(reason: "secret detail"), "internal error"),
        ]
        for (error, message) in cases {
            guard case let .renderError(actual) = error.renderResult else {
                XCTFail("expected .renderError for \(error)")
                continue
            }
            XCTAssertEqual(actual, message)
        }
    }

    func testLimits() {
        XCTAssertEqual(Limits.maxNodes, 5000)
        XCTAssertEqual(Limits.maxWorkUnits, 5000)
        XCTAssertEqual(Limits.maxPNGDimension, 8192)
        XCTAssertEqual(Limits.pngScale, 2)
    }

    // MARK: - Pie error picture

    /// The sizes are those the Rust renderer computes for the same settings.
    func testPieErrorPictureSizes() throws {
        var graph = Graph()
        graph.kind = .pie
        var config = LayoutConfig()

        let standard = try errorLayout(graph, config)
        XCTAssertEqual(standard.renderWidth, 512)
        XCTAssertEqual(standard.renderHeight, 109)
        XCTAssertEqual(standard.viewboxWidth, 2412)
        XCTAssertEqual(standard.viewboxHeight, 512)
        XCTAssertEqual(standard.message, "Syntax error in text")

        config.pie.errorViewboxWidth = 0
        config.pie.errorRenderWidth = .nan
        config.pie.errorViewboxHeight = 4.5
        let clamped = try errorLayout(graph, config)
        XCTAssertEqual(clamped.viewboxWidth, 1)
        XCTAssertEqual(clamped.renderWidth, 1)
        XCTAssertEqual(clamped.renderHeight, 5, "4.5 rounds away from zero")

        config.pie.errorRenderHeight = 0.25
        XCTAssertEqual(try errorLayout(graph, config).renderHeight, 1)
    }

    private func errorLayout(_ graph: Graph, _ config: LayoutConfig) throws -> ErrorLayout {
        let layout = Layout.pieError(for: graph, config: config)
        XCTAssertEqual(layout.kind, .pie)
        var found: ErrorLayout?
        if case let .error(error) = layout.diagram { found = error }
        let error = try XCTUnwrap(found, "expected an error layout")
        XCTAssertEqual(layout.width, error.renderWidth)
        XCTAssertEqual(layout.height, error.renderHeight)
        return error
    }
}
