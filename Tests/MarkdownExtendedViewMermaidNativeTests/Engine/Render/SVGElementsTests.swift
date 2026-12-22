// SVGElementsTests.swift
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

final class SVGElementsTests: XCTestCase {
    private let point = LayoutPoint(x: 1.255, y: -2)
    private let other = LayoutPoint(x: 3, y: 4.5)

    func testShapeAttributes() throws {
        let rect = LayoutRect(x: 1, y: 2.345, width: 30, height: 4)
        try assertMarkup("\(rect: rect)", #"x="1.00" y="2.35" width="30.00" height="4.00""#)
        try assertMarkup("\(lineFrom: point, to: other)", #"x1="1.25" y1="-2.00" x2="3.00" y2="4.50""#)
        try assertMarkup("\(circleAt: point, radius: 5)", #"cx="1.25" cy="-2.00" r="5.00""#)
        try assertMarkup(
            "\(ellipseAt: point, radiusX: 5, radiusY: 6)", #"cx="1.25" cy="-2.00" rx="5.00" ry="6.00""#
        )
    }

    func testPointList() throws {
        try assertMarkup("\(points: [point, other, point])", "1.25,-2.00 3.00,4.50 1.25,-2.00")
        try assertMarkup("\(points: [])", "")
    }

    func testDashPatternIsCheckedAndWrittenAgain() throws {
        let patterns: [String?: String] = [
            "4 4": "4 4", "5,3": "5 3", "10px 5px": "10px 5px", "2 , 3  4": "2 3 4", "7": "7",
            nil: "", "": "", "0 0": "", "none": "", "5 -1": "", "4 4\" onload=\"x": "", "inf 1": "",
        ]
        for (pattern, expected) in patterns {
            let attribute = expected.isEmpty ? "" : " stroke-dasharray=\"\(expected)\""
            XCTAssertEqual(try ("\(dashPattern: pattern)" as SVGMarkup).finished(), attribute, pattern ?? "nil")
        }
    }

    func testEdgeID() throws {
        try assertMarkup("\(edgeID: 12)", "edge-12")
    }

    func testLinkIsKeptAsData() throws {
        let link = NodeLink(url: "https://example.com/?a=1&b=\"2\"", title: "a<b", target: "_blank")
        XCTAssertEqual(
            try SVGElements.linked(link, "<path/>").finished(),
            "<g data-href=\"https://example.com/?a=1&amp;b=&quot;2&quot;\" data-target=\"_blank\">"
                + "<title>a&lt;b</title><path/></g>"
        )
        XCTAssertEqual(
            try SVGElements.linked(NodeLink(url: "#x"), "<path/>").finished(), "<g data-href=\"#x\"><path/></g>"
        )
        XCTAssertEqual(try SVGElements.linked(nil, "<path/>").finished(), "<path/>")
    }

    func testRotation() throws {
        XCTAssertEqual(
            try SVGElements.rotated(by: -90, around: point, "<path/>").finished(),
            "<g transform=\"rotate(-90 1.25 -2.00)\"><path/></g>"
        )
    }

    private func assertMarkup(_ markup: SVGMarkup, _ expected: String, line: UInt = #line) throws {
        XCTAssertEqual(try markup.finished(), expected, line: line)
    }
}
