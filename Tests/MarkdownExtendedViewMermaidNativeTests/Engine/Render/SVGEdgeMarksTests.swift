// SVGEdgeMarksTests.swift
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

final class SVGEdgeMarksTests: XCTestCase {
    func testDecorationsMatchRust() throws {
        let decorations: [String: EdgeDecoration] = [
            "circle": .circle, "cross": .cross, "diamond": .diamond, "diamondFilled": .diamondFilled,
            "crowsFootOne": .crowsFootOne, "crowsFootZeroOne": .crowsFootZeroOne,
            "crowsFootMany": .crowsFootMany, "crowsFootZeroMany": .crowsFootZeroMany,
        ]
        let expected = try RenderGoldens.helpers()
        let point = LayoutPoint(x: 10, y: 20.555)
        for (name, decoration) in decorations {
            let start = SVGEdgeMarks.decoration(
                decoration, at: point, angle: 33.3333, color: "#64748B", strokeWidth: 1.5, atStart: true
            )
            let end = SVGEdgeMarks.decoration(
                decoration, at: point, angle: -90, color: "red", strokeWidth: 2, atStart: false
            )
            XCTAssertEqual(try start.finished(), expected["decoration \(name) start"], name)
            XCTAssertEqual(try end.finished(), expected["decoration \(name) end"], name)
        }
    }

    func testArrowheadsMatchRust() throws {
        let expected = try RenderGoldens.helpers()
        for (width, name) in [(0, "0"), (1, "1"), (2, "2"), (3.5, "3.5"), (9, "9")] as [(Float, String)] {
            let arrowhead = SVGEdgeMarks.arrowhead(
                at: LayoutPoint(x: 5, y: -6.125), angle: 45.5, color: "red", strokeWidth: width
            )
            XCTAssertEqual(try arrowhead.finished(), expected["arrowhead \(name)"], name)
        }
    }

    func testAnglesMatchRust() throws {
        let bend: [(Float, Float)] = [(0, 0), (3, 4), (3, 0)]
        let routes: [([(Float, Float)], Bool)] = [
            ([], true), ([(1, 1)], false), (bend, true), (bend, false),
            ([(5, 5), (-3, 5)], false), ([(5, 5), (5, 5)], true),
        ]
        let expected = try RenderGoldens.helpers()
        for (index, (route, atStart)) in routes.enumerated() {
            let points = route.map { LayoutPoint(x: $0.0, y: $0.1) }
            let golden = try RenderGoldens.float(bits: XCTUnwrap(expected["angle \(index)"]))
            XCTAssertEqual(SVGEdgeMarks.angle(along: points, atStart: atStart), golden, "\(index)")
        }
    }

    func testColourIsFiltered() throws {
        let arrowhead = SVGEdgeMarks.arrowhead(
            at: LayoutPoint(x: 0, y: 0), angle: 0, color: "red\" onload=\"x", strokeWidth: 1
        )
        XCTAssertTrue(try arrowhead.finished().contains("fill=\"red onload=x\" stroke=\"red onload=x\""))
    }
}
