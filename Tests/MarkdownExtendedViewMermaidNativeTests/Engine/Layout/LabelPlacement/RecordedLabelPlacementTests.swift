// RecordedLabelPlacementTests.swift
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

/// Place the labels of each recorded layout in `file` whose name starts with one of
/// `prefixes`, and compare the positions with those of the Rust renderer, exactly.
private func assertPlacementsMatch(
    in file: String, prefixes: [String], expectedCount: Int, line: UInt = #line
) throws {
    let placements = try RecordedLabelPlacements.all(in: file).filter { placement in
        prefixes.contains(where: placement.name.hasPrefix)
    }
    XCTAssertEqual(placements.count, expectedCount, line: line)
    for placement in placements {
        var layout = placement.before
        try LabelPlacement.resolveAllLabelPositions(
            in: &layout, theme: .plain(fontSize: placement.fontSize), config: LayoutConfig()
        )
        for (index, edge) in layout.edges.enumerated() {
            let expected = placement.after.edges[index]
            let name = "\(placement.name), edge \(index)"
            XCTAssertEqual(edge.labelAnchor, expected.labelAnchor, name, line: line)
            XCTAssertEqual(edge.startLabelAnchor, expected.startLabelAnchor, name, line: line)
            XCTAssertEqual(edge.endLabelAnchor, expected.endLabelAnchor, name, line: line)
        }
    }
}

// The replays are spread over several classes, because classes can run in parallel.

final class RecordedFlowchartLabelTests: XCTestCase {
    func testFlowchartsMatchTheRustRenderer() throws {
        try assertPlacementsMatch(
            in: "diagrams.txt",
            prefixes: [
                "flowchart/basic", "flowchart/complex", "flowchart/cycles", "flowchart/dense",
                "flowchart/edges", "flowchart/ports", "flowchart/s",
            ],
            expectedCount: 10
        )
    }
}

final class RecordedBidirectionalLabelTests: XCTestCase {
    func testLabelsOfOppositeEdgesMatchTheRustRenderer() throws {
        try assertPlacementsMatch(
            in: "diagrams.txt", prefixes: ["flowchart/bidirectional_labels"], expectedCount: 1
        )
    }
}

final class RecordedGraphLabelTests: XCTestCase {
    func testOtherDiagramsMatchTheRustRenderer() throws {
        try assertPlacementsMatch(
            in: "diagrams.txt", prefixes: ["class/", "state/", "er/", "generated/"],
            expectedCount: 8
        )
    }

    func testRandomGeometryMatchesTheRustRenderer() throws {
        try assertPlacementsMatch(in: "random.txt", prefixes: ["random/"], expectedCount: 25)
    }
}

final class RecordedCrowdedLabelTests: XCTestCase {
    func testLabelsWithoutEnoughRoomMatchTheRustRenderer() throws {
        try assertPlacementsMatch(
            in: "crowded.txt",
            prefixes: [
                "crowded/76", "crowded/148", "crowded/843", "crowded/948", "crowded/1155",
            ],
            expectedCount: 5
        )
    }
}

final class RecordedLargeGroupLabelTests: XCTestCase {
    /// More than twelve labels that compete for the same room.
    func testALargeGroupOfLabelsMatchesTheRustRenderer() throws {
        try assertPlacementsMatch(
            in: "crowded.txt", prefixes: ["crowded/416"], expectedCount: 1
        )
    }
}
