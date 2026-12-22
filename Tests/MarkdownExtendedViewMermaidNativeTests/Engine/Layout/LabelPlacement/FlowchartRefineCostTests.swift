// FlowchartRefineCostTests.swift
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

final class FlowchartRefineCostTests: XCTestCase {
    /// `flowchart_refine_cost_penalizes_along_edge_drift` of the Rust renderer.
    func testAShiftAlongTheEdgeCostsMore() {
        let entry = LabelPlacement.FlowchartCenterLabelEntry(
            edgeIndex: 0,
            box: LabelPlacement.LabelBox(
                width: 18, height: 10, padding: EdgeLabelPadding(x: 2, y: 1.5)
            ),
            path: [LayoutPoint(0, 0), LayoutPoint(100, 0)],
            initialCenter: LayoutPoint(50, 12),
            initialPose: LabelPlacement.PathPose(along: 0.5, signedDistance: 12),
            currentCenter: LayoutPoint(50, 12), candidates: []
        )
        let noEdges = LabelPlacement.EdgeObstacles(paths: [], pad: 0)
        let near = LabelPlacement.flowchartCenterLabelRefineCost(
            entry, at: LayoutPoint(54, 12), others: [], nodes: [], edges: noEdges
        )
        let far = LabelPlacement.flowchartCenterLabelRefineCost(
            entry, at: LayoutPoint(90, 12), others: [], nodes: [], edges: noEdges
        )
        XCTAssertGreaterThan(far.primary, near.primary)
    }
}
