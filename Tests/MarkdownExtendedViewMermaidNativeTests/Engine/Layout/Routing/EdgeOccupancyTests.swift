// EdgeOccupancyTests.swift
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

final class EdgeOccupancyTests: XCTestCase {

    func testCountingUsedCellsStopsWhenCancelled() async {
        let result = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try EdgeOccupancy(cell: 8).overlapCount(
                [LayoutPoint(x: 0, y: 0), LayoutPoint(x: 800_000, y: 0)]
            )
        }.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
    }

    func testUsedCellsAreCounted() throws {
        var occupancy = EdgeOccupancy(cell: 8)
        try occupancy.addPath([LayoutPoint(x: 0, y: 0), LayoutPoint(x: 80, y: 0)])
        XCTAssertEqual(
            try occupancy.overlapCount([LayoutPoint(x: 0, y: 0), LayoutPoint(x: 160, y: 0)]), 12
        )
    }
}
