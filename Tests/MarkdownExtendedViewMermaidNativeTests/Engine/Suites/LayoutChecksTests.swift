// LayoutChecksTests.swift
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

/// The checks of the suites find what they look for.
final class LayoutChecksTests: XCTestCase {

    func testNumbersThatAreNotFiniteAreFoundInAttributes() {
        for value in ["NaN", "inf", "-inf", "+Infinity", "M 1,2 L NaN,4", "translate(3 -inf)"] {
            XCTAssertNotNil(LayoutChecks.notFiniteAttribute(in: "<path d=\"\(value)\"/>"), value)
        }
        for value in ["", "none", "sans-serif", "infoBox", "nanny", "1.5"] {
            XCTAssertNil(LayoutChecks.notFiniteAttribute(in: "<a b=\"\(value)\">inf</a>"), value)
        }
    }

    func testSegmentsMeetRectangles() {
        let rect = LayoutRect(x: 10, y: 10, width: 20, height: 10)
        func meets(_ x1: Float, _ y1: Float, _ x2: Float, _ y2: Float) -> Bool {
            LayoutChecks.crosses([LayoutPoint(x: x1, y: y1), LayoutPoint(x: x2, y: y2)], rect)
        }
        XCTAssertTrue(meets(0, 15, 40, 15), "through")
        XCTAssertTrue(meets(12, 12, 14, 14), "inside")
        XCTAssertTrue(meets(5, 5, 20, 20), "over a corner")
        XCTAssertTrue(meets(0, 10, 40, 10), "along a side")
        XCTAssertFalse(meets(0, 15, 9, 15), "ends before")
        XCTAssertFalse(meets(0, 9, 40, 9), "above")
        XCTAssertFalse(meets(0, 25, 25, 41), "past a corner")
    }
}
