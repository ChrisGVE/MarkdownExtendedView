// SequenceWorkUnitsTests.swift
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

/// The parts of a sequence diagram that a source can repeat without a new message.
final class SequenceWorkUnitsTests: XCTestCase {

    private func count(_ source: String) throws -> Int {
        try WorkUnits.count(in: MermaidParser.parse(source).graph)
    }

    /// A frame counts once, and once more for each of its branches.
    func testBranchesAndBoxesCount() throws {
        let plain = "sequenceDiagram\nA->>B: x"
        XCTAssertEqual(try count(plain), 3)
        XCTAssertEqual(try count(plain + "\nloop a\nend"), 5)
        XCTAssertEqual(try count(plain + "\nalt a\nelse b\nelse c\nend\nopt d\nend"), 9)
        XCTAssertEqual(try count(plain + "\nbox Red Team\nparticipant A\nend\nbox\nparticipant B\nend"), 5)
    }

    private func assertLimit(
        ofParts parts: Int, line: UInt = #line, _ source: (_ count: Int) -> String
    ) throws {
        let largest = Limits.maxWorkUnits - parts
        let graph = try MermaidParser.parse(source(largest)).graph
        XCTAssertEqual(WorkUnits.count(in: graph), Limits.maxWorkUnits, line: line)
        XCTAssertNoThrow(try WorkUnits.check(graph), line: line)
        XCTAssertThrowsError(try WorkUnits.check(MermaidParser.parse(source(largest + 1)).graph), line: line) {
            XCTAssertEqual($0 as? MermaidError, .tooLarge, line: line)
        }
    }

    func testBranchesOfOneFrameAreLimited() throws {
        try assertLimit(ofParts: 2) { count in
            "sequenceDiagram\nalt a\n" + String(repeating: "else\n", count: count) + "end"
        }
    }

    func testBoxesAreLimited() throws {
        try assertLimit(ofParts: 0) { count in
            "sequenceDiagram\n" + String(repeating: "box\nend\n", count: count)
        }
    }
}
