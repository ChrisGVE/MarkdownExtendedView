// PairSeparationTests.swift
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

final class PairSeparationTests: XCTestCase {

    /// One round can look at a great number of overlapping pairs.
    func testSeparationStopsWhenCancelled() async {
        let result = await Task {
            let box = LabelPlacement.LabelBox(width: 18, height: 10, padding: EdgeLabelPadding(x: 2, y: 1.5))
            let entry = LabelPlacement.FlowchartCenterLabelEntry(
                edgeIndex: 0, box: box, path: [LayoutPoint(0, 0), LayoutPoint(100, 0)],
                initialCenter: LayoutPoint(50, 0),
                initialPose: LabelPlacement.PathPose(along: 0.5, signedDistance: 0),
                currentCenter: LayoutPoint(50, 0), candidates: []
            )
            var entries = [entry, entry]
            let obstacles = LabelPlacement.CenterLabelObstacles(
                scene: LabelPlacement.Scene(kind: .flowchart, fontSize: 14, nodes: SortedMap(), subgraphs: []),
                bounds: nil, paths: [], padding: box.padding
            )
            withUnsafeCurrentTask { $0?.cancel() }
            return try LabelPlacement.separateOnePair(
                of: &entries, around: obstacles, addsSeparationCandidates: false
            )
        }.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
    }
}
