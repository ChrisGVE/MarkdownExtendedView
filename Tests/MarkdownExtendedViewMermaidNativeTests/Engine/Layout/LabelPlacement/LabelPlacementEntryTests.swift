// LabelPlacementEntryTests.swift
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

final class LabelPlacementEntryTests: XCTestCase {
    private func layout(diagram: DiagramData = .graph(stateNotes: [])) -> Layout {
        Layout(
            kind: .flowchart, nodes: SortedMap(),
            edges: [
                .plain(points: [LayoutPoint(0, 50), LayoutPoint(100, 50)], label: .sized(30, 10)),
                .plain(points: [LayoutPoint(0, 60), LayoutPoint(100, 60)]),
            ],
            subgraphs: [], width: 100, height: 100, diagram: diagram
        )
    }

    private func place(_ layout: Layout) throws -> Layout {
        var layout = layout
        try LabelPlacement.resolveAllLabelPositions(
            in: &layout, theme: .plain(fontSize: 14), config: LayoutConfig()
        )
        return layout
    }

    func testOnlyEdgesWithLabelsGetAnchors() throws {
        let placed = try place(layout())
        XCTAssertNotNil(placed.edges[0].labelAnchor)
        XCTAssertNil(placed.edges[0].startLabelAnchor)
        XCTAssertNil(placed.edges[1].labelAnchor)
    }

    func testLayoutsOfOtherDiagramsAreLeftAlone() throws {
        let picture = ErrorLayout(
            viewboxWidth: 1, viewboxHeight: 1, renderWidth: 1, renderHeight: 1, message: "",
            version: "", textX: 0, textY: 0, textSize: 1, versionX: 0, versionY: 0,
            versionSize: 1, iconScale: 1, iconTx: 0, iconTy: 0
        )
        let other = layout(diagram: .error(picture))
        XCTAssertEqual(try place(other), other)
    }

    func testCancellationStopsThePlacement() async {
        let layout = layout()
        let task = Task { () -> Layout in
            // Wait for the cancellation, so that the placement starts cancelled.
            while !Task.isCancelled { await Task.yield() }
            return try self.place(layout)
        }
        task.cancel()
        do {
            _ = try await task.value
            XCTFail("the placement should have stopped")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }
}
