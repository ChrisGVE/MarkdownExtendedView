// EdgeGeometryTests.swift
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

final class EdgeGeometryTests: XCTestCase {
    func testInsetsShortenLongSegments() {
        let path = [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 10, y: 0), LayoutPoint(x: 20, y: 0)]
        XCTAssertEqual(
            EdgeGeometry.applyingInsets(to: path, start: 3, end: 4),
            [LayoutPoint(x: 3, y: 0), LayoutPoint(x: 10, y: 0), LayoutPoint(x: 16, y: 0)]
        )
    }

    func testInsetsLeaveShortPathsAlone() {
        let short = [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 2, y: 0)]
        XCTAssertEqual(EdgeGeometry.applyingInsets(to: short, start: 3, end: 3), short)
        let single = [LayoutPoint(x: 1, y: 1)]
        XCTAssertEqual(EdgeGeometry.applyingInsets(to: single, start: 3, end: 3), single)
        XCTAssertEqual(EdgeGeometry.applyingInsets(to: [], start: 3, end: 3), [])
    }

    func testOnlyClassDiagramsShortenPathsForArrowheads() {
        XCTAssertEqual(EdgeGeometry.arrowheadInset(kind: .class, arrowhead: .openTriangle), 17)
        XCTAssertEqual(EdgeGeometry.arrowheadInset(kind: .class, arrowhead: .classDependency), 5)
        XCTAssertEqual(EdgeGeometry.arrowheadInset(kind: .class, arrowhead: nil), 4)
        XCTAssertEqual(EdgeGeometry.arrowheadInset(kind: .flowchart, arrowhead: .openTriangle), 0)
    }

    func testLabelPaddingDependsOnTheKind() {
        XCTAssertEqual(EdgeLabelPadding.center(for: .flowchart), EdgeLabelPadding(x: 4.5, y: 2.2))
        XCTAssertEqual(EdgeLabelPadding.center(for: .class), EdgeLabelPadding(x: 4, y: 2))
        XCTAssertEqual(EdgeLabelPadding.endpoint(for: .class), EdgeLabelPadding(x: 3.2, y: 1.6))
        XCTAssertEqual(EdgeLabelPadding.endpoint(for: .er), EdgeLabelPadding(x: 3, y: 1.6))
    }
}
