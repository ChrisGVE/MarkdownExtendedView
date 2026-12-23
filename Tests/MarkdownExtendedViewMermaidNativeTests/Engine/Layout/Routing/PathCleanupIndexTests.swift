// PathCleanupIndexTests.swift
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

/// Compares the lookups that make the path cleanup fast with plain comparisons of
/// everything. Results have to be equal to the last bit.
final class PathCleanupIndexTests: XCTestCase {
    /// Layouts of all kinds, see `GeneratedLayout`.
    private let layouts = (0..<80).map { GeneratedLayout(seed: $0) }

    func testTheIndexFindsTheConflictsOfAPlainComparison() {
        for layout in layouts {
            let others = layout.paths.suffix(20).flatMap { Array(Routing.PathSegments($0)) }
            var index = PathCleanup.SegmentIndex()
            for path in layout.paths.suffix(20) { index.append(path) }
            for path in layout.paths.prefix(20) {
                let expected = Routing.edgeCrossings(of: path, withExisting: others)
                var crossings = 0
                var overlap: Float = 0
                for segment in Routing.PathSegments(path) {
                    crossings += index.crossings(of: segment)
                    for length in index.overlaps(of: segment, skippingSharedEnds: true) {
                        overlap += length
                    }
                }
                XCTAssertEqual(crossings, expected.crossings)
                XCTAssertEqual(overlap.isNaN, expected.overlap.isNaN)
                if !overlap.isNaN { XCTAssertEqual(overlap, expected.overlap) }
            }
        }
    }

    func testRemovedSegmentsAreNotFoundUntilTheyAreInsertedAgain() {
        let across = Routing.Segment(start: LayoutPoint(0, 5), end: LayoutPoint(100, 5))
        var index = PathCleanup.SegmentIndex()
        index.append([LayoutPoint(10, 0), LayoutPoint(10, 10), LayoutPoint(20, 10), LayoutPoint(20, 0)])
        let second = index.endIndex
        index.append([LayoutPoint(30, 0), LayoutPoint(35, 10)])
        XCTAssertEqual(index.crossings(of: across), 3)
        index.remove(0..<second)
        XCTAssertEqual(index.crossings(of: across), 1)
        index.remove(second..<index.endIndex)
        XCTAssertEqual(index.crossings(of: across), 0)
        index.insert([LayoutPoint(40, 0), LayoutPoint(40, 10)], at: 0)
        XCTAssertEqual(index.crossings(of: across), 1)
    }

    func testOverlapsAreListedInTheOrderOfTheSegments() {
        let along = Routing.Segment(start: LayoutPoint(0, 5), end: LayoutPoint(128, 5))
        var index = PathCleanup.SegmentIndex()
        // Not in the order of their positions.
        index.append([LayoutPoint(48, 5), LayoutPoint(64, 5)])
        index.append([LayoutPoint(8, 5), LayoutPoint(12, 5)])
        index.append([LayoutPoint(128, 5), LayoutPoint(120, 5)])
        XCTAssertEqual(index.overlaps(of: along, skippingSharedEnds: false), [16, 4, 8])
        XCTAssertEqual(index.overlaps(of: along, skippingSharedEnds: true), [16, 4])
    }

    func testNodesAreHitAsInAPlainComparison() {
        for layout in layouts {
            let boxes = PathCleanup.NodeBoxes(layout.nodes)
            for (edge, path) in zip(layout.graph.edges, layout.paths) {
                let others = boxes.others(fromId: edge.from, toId: edge.to)
                let expected = layout.nodes.map(\.1).filter { node in
                    !node.hidden && node.anchorSubgraph == nil && node.id != edge.from && node.id != edge.to
                }.map { Routing.box(of: $0) }
                var isHit = false
                for segment in Routing.PathSegments(path) {
                    let hit = expected.filter {
                        Routing.segmentIntersectsRect(from: segment.start, to: segment.end, $0)
                    }
                    XCTAssertEqual(others.hit(by: segment), hit)
                    isHit = isHit || !hit.isEmpty
                }
                XCTAssertEqual(others.areHit(by: path), isHit)
            }
        }
    }
}
