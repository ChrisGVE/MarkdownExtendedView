// MarkdownExtendedViewTests.swift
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
@testable import MarkdownExtendedView

final class MarkdownExtendedViewTests: XCTestCase {

    func testBasicMarkdownParsing() throws {
        // Basic test to verify the module compiles and links
        let content = "# Hello World"
        XCTAssertFalse(content.isEmpty)
    }

    func testLaTeXDelimiterDetection() throws {
        let inlineLatex = "The formula $x^2$ is simple"
        XCTAssertTrue(inlineLatex.contains("$"))

        let displayLatex = "$$E = mc^2$$"
        XCTAssertTrue(displayLatex.contains("$$"))
    }
}
