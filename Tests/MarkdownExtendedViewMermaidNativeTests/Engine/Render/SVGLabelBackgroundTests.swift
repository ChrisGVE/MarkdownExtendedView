// SVGLabelBackgroundTests.swift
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

final class SVGLabelBackgroundTests: XCTestCase {
    /// 450 random labels beside routes of 0 to 4 points, a third of them for each of
    /// three diagram kinds.
    func testGapAndVisibilityMatchRust() throws {
        let rows = try RenderGoldens.rows(of: "backgrounds.txt").filter { $0[0] != "fromCenter" }
        XCTAssertEqual(rows.count, 450)
        for (index, row) in rows.enumerated() {
            let kind = try XCTUnwrap(DiagramKind(rawValue: row[0]))
            let rect = try rect(row[2])
            let points = try row[3].split(separator: " ").map { pair in
                let values = try pair.split(separator: ",").map { try RenderGoldens.float(bits: $0) }
                return LayoutPoint(x: values[0], y: values[1])
            }
            XCTAssertEqual(
                SVGLabelBackground.gap(between: points, and: rect), try RenderGoldens.float(bits: row[4]), "\(index)"
            )
            XCTAssertEqual(
                SVGLabelBackground.isVisible(rect, for: position(row[1]), along: points, in: kind),
                row[5] == "true", "\(index)"
            )
        }
    }

    func testRectMatchesRust() throws {
        let row = try XCTUnwrap(RenderGoldens.rows(of: "backgrounds.txt").first { $0[0] == "fromCenter" })
        let actual = SVGLabelBackground.rect(
            around: LayoutPoint(x: 12.3, y: 45.6), width: 78.9, height: 1, paddingX: 4.4, paddingY: -3
        )
        XCTAssertEqual(actual, try rect(row[1]))
    }

    private func position(_ name: String) -> SVGLabelBackground.Position {
        switch name {
        case "start": return .start
        case "end": return .end
        default: return .center
        }
    }

    private func rect(_ field: String) throws -> LayoutRect {
        let values = try field.split(separator: " ").map { try RenderGoldens.float(bits: $0) }
        return LayoutRect(x: values[0], y: values[1], width: values[2], height: values[3])
    }
}
