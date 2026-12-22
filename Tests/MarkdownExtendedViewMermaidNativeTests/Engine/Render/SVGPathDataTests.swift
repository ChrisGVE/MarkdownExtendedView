// SVGPathDataTests.swift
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

final class SVGPathDataTests: XCTestCase {
    private let routes: [String: [(Float, Float)]] = [
        "empty": [],
        "one": [(1.5, -2.25)],
        "repeated": [(1.0, 1.0), (1.0004, 1.0004), (1.0, 1.0)],
        "two": [(0.0, 0.0), (10.0, 20.12345)],
        "near": [(0.0, 0.0), (0.0005, 0.0), (5.0, 5.0), (5.0009, 4.9995), (9.0, -3.0)],
        "five": [(0.1, 0.2), (30.3, 40.4), (50.5, 10.6), (70.7, 80.8), (99.9, 1234.5677)],
    ]

    func testPathsMatchRust() throws {
        let expected = try RenderGoldens.helpers()
        for (name, route) in routes {
            let points = route.map { LayoutPoint(x: $0.0, y: $0.1) }
            XCTAssertEqual(try SVGPathData.polyline(points).finished(), expected["polyline \(name)"], name)
            XCTAssertEqual(try SVGPathData.basisCurve(points).finished(), expected["basis \(name)"], name)
        }
    }
}
