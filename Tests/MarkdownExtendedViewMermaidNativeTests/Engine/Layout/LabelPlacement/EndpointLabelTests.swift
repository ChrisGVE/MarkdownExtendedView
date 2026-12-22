// EndpointLabelTests.swift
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

final class EndpointLabelTests: XCTestCase {
    /// `class_endpoint_label_anchor_stays_near_endpoint` of the Rust renderer.
    func testClassLabelStaysNearTheEndOfItsEdge() throws {
        let offset: Float = 3.8
        let context = LabelPlacement.LabelPenaltyContext(
            kind: .class, occupied: LabelPlacement.ObstacleGrid(), nodeObstacleCount: 0,
            edgeObstacles: LabelPlacement.EdgeObstacles(paths: [], pad: 0), edgeIndex: 0,
            ownPath: [LayoutPoint(0, 0), LayoutPoint(0, 120)], bounds: nil
        )
        let position = try XCTUnwrap(
            LabelPlacement.edgeEndpointLabelPositionWithAvoid(
                of: LabelPlacement.LabelBox(
                    width: 12, height: 16, padding: EdgeLabelPadding(x: 3.2, y: 1.6)
                ),
                atStart: true, offset: offset, in: context
            )
        )
        XCTAssertLessThanOrEqual(position.y, offset * 1.4 + 0.25)
    }
    /// The positions are results of `edge_endpoint_label_position` of
    /// mermaid-rs-renderer 0.2.2, given by their bit patterns.
    func testUnobstructedPosition() {
        let edge = EdgeLayout.plain(
            points: [LayoutPoint(10, 20), LayoutPoint(43, 64), LayoutPoint(50, 90)]
        )
        XCTAssertEqual(
            LabelPlacement.edgeEndpointLabelPosition(of: edge, atStart: true, offset: 10.5),
            LayoutPoint(Float(bitPattern: 0x4126_b851), Float(bitPattern: 0x4218_3d71))
        )
        XCTAssertEqual(
            LabelPlacement.edgeEndpointLabelPosition(of: edge, atStart: false, offset: 10.5),
            LayoutPoint(Float(bitPattern: 0x4261_44f9), Float(bitPattern: 0x4292_26c6))
        )
    }

    func testNoPositionWithoutADirection() {
        let doubled = EdgeLayout.plain(
            points: [LayoutPoint(10, 20), LayoutPoint(10, 20), LayoutPoint(50, 90)]
        )
        let single = EdgeLayout.plain(points: [LayoutPoint(1, 1)])
        for (edge, atStart) in [(doubled, true), (single, true), (single, false)] {
            XCTAssertNil(
                LabelPlacement.edgeEndpointLabelPosition(of: edge, atStart: atStart, offset: 10.5)
            )
        }
    }
}
