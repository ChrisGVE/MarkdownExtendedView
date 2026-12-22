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

    func testDashPatternIsOptionalAndFiltered() throws {
        try assertMarkup("\(dashPattern: nil)", "")
        try assertMarkup("\(dashPattern: "4 4\" onload=\"x")", " stroke-dasharray=\"4 4 onload=x\"")
    }

    func testEdgeID() throws {
        try assertMarkup("\(edgeID: 12)", "edge-12")
    }

    func testLinkAttributesMatchRust() throws {
        let expected = try RenderGoldens.helpers()
        let links = [
            "link plain": NodeLink(url: "https://example.com/?a=1&b=\"2\""),
            "link blank": NodeLink(url: "#x", target: "_blank"),
            "link self": NodeLink(url: "#x", target: "_self\""),
        ]
        for (name, link) in links {
            XCTAssertEqual(try SVGElements.linkAttributes(link).finished(), expected[name], name)
        }
    }

    func testLinkWrapsItsContent() throws {
        let link = NodeLink(url: "#x", title: "a<b")
        XCTAssertEqual(
            try SVGElements.linked(link, "<g/>").finished(),
            "<a href=\"#x\" xlink:href=\"#x\"><title>a&lt;b</title><g/></a>"
        )
        XCTAssertEqual(try SVGElements.linked(nil, "<g/>").finished(), "<g/>")
    }

    private func assertMarkup(_ markup: SVGMarkup, _ expected: String, line: UInt = #line) throws {
        XCTAssertEqual(try markup.finished(), expected, line: line)
    }
}
