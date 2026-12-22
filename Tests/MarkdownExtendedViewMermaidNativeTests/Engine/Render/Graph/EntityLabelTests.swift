// EntityLabelTests.swift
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

/// The expected values were printed by the Rust renderer, version 0.2.2.
final class EntityLabelTests: XCTestCase {
    private func attribute(_ dataType: String, _ name: String, _ keys: EntityLabel.Key...) -> EntityLabel.Attribute {
        EntityLabel.Attribute(name: name, dataType: dataType, keys: keys)
    }

    func testReadsTheNameAndTheAttributes() {
        let label = EntityLabel(lines: ["A", " B ", "", "---", "int id PK"])
        XCTAssertEqual(label.title, "B")
        XCTAssertEqual(label.attributes, [attribute("int", "id", .primary)])
    }

    func testFindsKeysAnywhereInALine() {
        let label = EntityLabel(lines: [
            "A", "---", "PK;,FK int x", ",;pk;, a b", "fk,no,uk,x c d", "Pk", "---",
            "int\u{3000}y \"the PK of y\"", "pkx z",
        ])
        XCTAssertEqual(label.title, "A")
        XCTAssertEqual(label.attributes, [
            attribute("int", "x", .foreign), attribute("a", "b", .primary),
            attribute("c", "d", .foreign, .unique), attribute("int", "y \"the of y\"", .primary),
            attribute("pkx", "z"),
        ])
    }

    func testLabelsWithoutATable() {
        for (lines, title) in [(["A", "int id PK"], "int id PK"), ([], ""), (["---", "a"], "a")] {
            let label = EntityLabel(lines: lines)
            XCTAssertEqual(label.title, title)
            XCTAssertEqual(label.attributes, [])
        }
        let separators = EntityLabel(lines: ["A", "---", ", b", ";;"])
        XCTAssertEqual(separators.attributes, [attribute(",", "b"), attribute("", ";;")])
    }
}
