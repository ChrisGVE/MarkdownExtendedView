// SequenceSuiteTests.swift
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

/// The tests of sequence layouts in the suites of the Rust renderer, with the same
/// tolerances. What they check of the document drawn from a layout is not checked here.
final class SequenceSuiteTests: XCTestCase {

    // MARK: Unit tests of the label placement

    private let path = [LayoutPoint(0, 0), LayoutPoint(140, 0)]
    private let label = TextBlock(lines: ["msg"], width: 36, height: 14)

    private func centerAnchor(around occupied: [LayoutRect]) -> LayoutPoint {
        SequenceLabelSearch(
            paths: [path], occupied: occupied, fontSize: Theme.mermaidDefault.fontSize
        ).centerAnchor(for: label, at: 0)
    }

    func testCenterLabelPrefersOptimalGapBand() {
        let anchor = centerAnchor(around: [])
        let gap = SequencePathGeometry.gap(
            from: path, to: SequenceLabelPlace.center.area(of: label, at: anchor)
        )
        let (target, tooClose) = SequenceLabelPlace.centerGapProfile(labelHeight: label.height)
        XCTAssertGreaterThan(gap, tooClose)
        XCTAssertEqual(gap, target, accuracy: 2)
        XCTAssertLessThanOrEqual(gap, SequenceLabelPlace.centerGapMax + 1)
    }

    func testCenterLabelMovesOffPathWhenPathIsBlocked() {
        let anchor = centerAnchor(around: [LayoutRect(-20, -10, 180, 20)])
        XCTAssertGreaterThan(abs(anchor.y), 4)
        XCTAssertEqual(anchor.x, 70, accuracy: 8)
    }

    // MARK: Diagrams

    /// The conditions of nested frames can be wider than their frame.
    func testNestedAltWithWideSectionLabels() throws {
        let layout = try layout(of: "sequence/nested_alt default theme")
        XCTAssertEqual(try data(of: layout).frames.count, 3)
        LayoutChecks.assertWellFormed(layout, "nested_alt")
    }

    func testBasicUsesActorGeometryOfMermaid() throws {
        let layout = try layout(of: "sequence/basic")
        let alice = try XCTUnwrap(layout.nodes["Alice"])
        let bob = try XCTUnwrap(layout.nodes["Bob"])
        for actor in [alice, bob] {
            XCTAssertEqual(actor.width, 150, accuracy: 0.01)
            XCTAssertEqual(actor.height, 65, accuracy: 0.01)
        }
        XCTAssertEqual(center(alice), 75, accuracy: 0.01)
        XCTAssertEqual(center(bob), 275, accuracy: 0.01)
        XCTAssertEqual(center(bob) - center(alice), 200, accuracy: 0.01)
        // The document has a margin of 50 at the sides, and of 10 above and below.
        XCTAssertEqual(layout.width, 450 - 100, accuracy: 0.01)
        XCTAssertEqual(layout.height, 265 - 20, accuracy: 8)
    }

    func testFramesKeepsLanePitchOfMermaid() throws {
        let layout = try layout(of: "sequence/frames")
        let centers = try ["Client", "API", "DB"].map { center(try XCTUnwrap(layout.nodes[$0])) }
        XCTAssertEqual(centers[1] - centers[0], 200, accuracy: 0.01)
        XCTAssertEqual(centers[2] - centers[1], 200, accuracy: 0.01)
        XCTAssertEqual(layout.width, 550, accuracy: 0.01)
    }

    func testAltFrameGeometryMatchesMermaid() throws {
        let layout = try layout(of: "sequence/frames")
        let frame = try XCTUnwrap(data(of: layout).frames.first)
        let client = center(try XCTUnwrap(layout.nodes["Client"]))
        let api = center(try XCTUnwrap(layout.nodes["API"]))
        XCTAssertLessThan(frame.x, client)
        XCTAssertGreaterThan(frame.x + frame.width, api)
        XCTAssertEqual(frame.x, 64, accuracy: 5)
        XCTAssertEqual(frame.width, 226, accuracy: 12)

        let tab = frame.labelBox
        XCTAssertEqual(tab.x, frame.x, accuracy: 0.01)
        XCTAssertEqual(tab.y, frame.y, accuracy: 0.01)
        XCTAssertTrue(tab.width > 30 && tab.width < 80, "\(tab.width)")
        XCTAssertTrue(tab.height > 10 && tab.height < 30, "\(tab.height)")

        let divider = try XCTUnwrap(frame.dividers.first)
        XCTAssertTrue(divider > frame.y && divider < frame.y + frame.height, "\(divider)")
    }

    func testMessageLabelsAreClearOfOtherLifelines() throws {
        for name in ["sequence/basic", "sequence/frames"] {
            let layout = try layout(of: name)
            LayoutChecks.assertWellFormed(layout, name)
            XCTAssertEqual(try LayoutInvariants.validateLayoutInvariants(layout), [], name)
            for edge in layout.edges {
                let label = try XCTUnwrap(edge.label)
                let anchor = try XCTUnwrap(edge.labelAnchor)
                let area = LayoutRect(
                    anchor.x - label.width / 2 - 4, anchor.y - label.height / 2 - 2,
                    label.width + 8, label.height + 4
                )
                for line in try data(of: layout).lifelines
                where line.id != edge.from && line.id != edge.to {
                    XCTAssertFalse(
                        LayoutInvariants.rectsOverlap(
                            area, LayoutRect(line.x - 1.5, line.y1, 3, line.y2 - line.y1)
                        ),
                        "\(name): label of \(edge.from)->\(edge.to) overlaps lifeline \(line.id)"
                    )
                }
            }
        }
    }

    // MARK: Helpers

    private func layout(of name: String) throws -> Layout {
        try SequenceRecordings.fixture(name).computedLayout()
    }

    private func data(of layout: Layout) throws -> SequenceData {
        guard case let .sequence(data) = layout.diagram else {
            throw MermaidError.unsupported(layout.kind)
        }
        return data
    }

    private func center(_ node: NodeLayout) -> Float {
        node.x + node.width / 2
    }
}
