// AccessibilityHelpersTests.swift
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

/// Accessibility label + title extraction (PRD F7 / T10).
final class AccessibilityHelpersTests: XCTestCase {

    // MARK: - Type detection

    func testDetectsEachMVPType() {
        XCTAssertEqual(MermaidAccessibility.detectType(from: "flowchart LR\nA-->B"), .flowchart)
        XCTAssertEqual(MermaidAccessibility.detectType(from: "graph TD\nA-->B"), .flowchart)
        XCTAssertEqual(MermaidAccessibility.detectType(from: "sequenceDiagram\nA->>B: hi"), .sequence)
        XCTAssertEqual(MermaidAccessibility.detectType(from: "classDiagram\nClass01 <|-- Class02"), .classDiagram)
        XCTAssertEqual(MermaidAccessibility.detectType(from: "stateDiagram-v2\n[*] --> S1"), .stateDiagram)
        XCTAssertEqual(MermaidAccessibility.detectType(from: "erDiagram\nA ||--o{ B : has"), .erDiagram)
        XCTAssertEqual(MermaidAccessibility.detectType(from: "pie title Pets\n\"Dogs\": 50"), .pie)
        XCTAssertEqual(MermaidAccessibility.detectType(from: "gantt\ntitle Plan"), .gantt)
    }

    func testIgnoresLeadingCommentsAndBlankLines() {
        let src = "\n%% a comment\n\nflowchart LR\nA-->B"
        XCTAssertEqual(MermaidAccessibility.detectType(from: src), .flowchart)
    }

    func testUnknownType() {
        XCTAssertEqual(MermaidAccessibility.detectType(from: "journey\n title x"), .unknown)
        XCTAssertEqual(MermaidAccessibility.detectType(from: ""), .unknown)
    }

    // MARK: - Title extraction

    func testPieTitleExtractedQuotedAndUnquoted() {
        XCTAssertEqual(MermaidAccessibility.extractTitle(from: "pie title Favourite Pets", type: .pie), "Favourite Pets")
        XCTAssertEqual(MermaidAccessibility.extractTitle(from: #"pie title "My Pets""#, type: .pie), "My Pets")
    }

    /// Lowercasing `İ` makes a text longer, so positions in the two forms differ.
    func testPieTitleAfterLettersThatChangeLengthInLowercase() {
        XCTAssertEqual(MermaidAccessibility.extractTitle(from: "pie İ title abc", type: .pie), "abc")
        XCTAssertEqual(MermaidAccessibility.extractTitle(from: "pie İİ TITLE a", type: .pie), "a")
        XCTAssertEqual(MermaidAccessibility.label(for: "pie İİ title a\n \"x\": 1"), "Pie chart diagram: a")
    }

    func testGanttTitleExtractedFromOwnLine() {
        let src = "gantt\n  dateFormat YYYY-MM-DD\n  title Project Plan\n  section A"
        XCTAssertEqual(MermaidAccessibility.extractTitle(from: src, type: .gantt), "Project Plan")
    }

    func testNoTitleReturnsNil() {
        XCTAssertNil(MermaidAccessibility.extractTitle(from: "flowchart LR\nA-->B", type: .flowchart))
        XCTAssertNil(MermaidAccessibility.extractTitle(from: "pie\n\"Dogs\": 1", type: .pie))
    }

    // MARK: - Label composition (F7-AC1 titled, F7-AC4 untitled)

    func testTitledLabelContainsTypeAndTitle() {
        let label = MermaidAccessibility.label(for: "pie title Favourite Pets\n\"Dogs\": 50")
        XCTAssertEqual(label, "Pie chart diagram: Favourite Pets")
    }

    func testUntitledLabelContainsTypeAndTrimmedSource() {
        let label = MermaidAccessibility.label(for: "flowchart LR\nA-->B")
        XCTAssertEqual(label, "Flowchart diagram: flowchart LR\nA-->B")
    }

    func testLongUntitledSourceIsTruncatedWithEllipsis() {
        let long = "flowchart LR\n" + String(repeating: "A-->B\n", count: 400)
        let label = MermaidAccessibility.label(for: long)
        XCTAssertTrue(label.hasPrefix("Flowchart diagram: "))
        XCTAssertTrue(label.hasSuffix("…"))
        // "Flowchart diagram: " (19) + 500 source chars + "…".
        XCTAssertEqual(label.count, 19 + MermaidAccessibility.maxSourceChars + 1)
    }
}
