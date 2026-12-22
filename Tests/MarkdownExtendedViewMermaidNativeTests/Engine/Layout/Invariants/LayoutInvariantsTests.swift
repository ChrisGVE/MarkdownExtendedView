// LayoutInvariantsTests.swift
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

/// Checks layouts and compares the reports with those of the Rust renderer: the same
/// rules, for the same parts, in the same order.
final class LayoutInvariantsTests: XCTestCase {

    private struct CheckedLayout: Decodable {
        var name: String
        var layout: RecordedGraphLayout
        var errors: [String]
    }

    private func checkedLayouts() throws -> [CheckedLayout] {
        try ObjectiveRecordings.cases(CheckedLayout.self, "invariants")
    }

    func testReportsMatchTheRustRenderer() throws {
        let cases = try checkedLayouts()
        XCTAssertGreaterThanOrEqual(cases.count, 80)
        for entry in cases {
            let errors = try LayoutInvariants.validateLayoutInvariants(entry.layout.layout())
            XCTAssertEqual(errors.map(\.description), entry.errors, entry.name)
        }
    }

    func testEveryMessageIsRecorded() throws {
        let recorded = try checkedLayouts().flatMap(\.errors)
        let messages = [
            "must be finite", "must be positive", "must be non-negative",
            "rectangle exceeds layout bounds", "must contain at least two points",
            "label is missing its anchor", "flowchart subgraphs 'One' and 'Two' overlap",
            "route overlaps its own center label box", "route intersects non-endpoint node 'c'",
        ]
        for message in messages {
            XCTAssertTrue(recorded.contains { $0.hasSuffix(": \(message)") }, message)
        }
    }

    /// The general rules hold for a kind that has no rules of its own here.
    func testOtherKindsAreCheckedByTheGeneralRules() throws {
        let layout = Layout(
            kind: .pie, nodes: SortedMap(), edges: [], subgraphs: [], width: -5, height: 6,
            diagram: .pie(PieData(slices: [], legend: [], center: LayoutPoint(1, 1), radius: 1))
        )
        XCTAssertEqual(
            try LayoutInvariants.validateLayoutInvariants(layout),
            [LayoutInvariantError(path: "layout.width", message: "must be positive")]
        )
    }
}
