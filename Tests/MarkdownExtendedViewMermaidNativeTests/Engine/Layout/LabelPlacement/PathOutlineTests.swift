// PathOutlineTests.swift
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

/// Compares questions that leave out most segments of a path with the same questions
/// about all of them. Results have to be equal to the last bit.
final class PathOutlineTests: XCTestCase {
    private typealias PathOutline = LabelPlacement.PathOutline

    /// Paths of all kinds with places near their points.
    private func forEachPlace(_ body: (_ path: [LayoutPoint], _ place: LayoutRect) -> Void) {
        for seed in 0..<60 {
            var numbers = RepeatableNumbers(seed: seed + 5000)
            for path in GeneratedLayout(seed: seed).paths.prefix(6) {
                for _ in 0..<6 {
                    let near = path.isEmpty ? LayoutPoint(0, 0) : numbers.pick(path)
                    body(path, LayoutRect(
                        near.x + numbers.number(-90, 90, unit: 3),
                        near.y + numbers.number(-90, 90, unit: 3),
                        numbers.number(0, 80, unit: 4), numbers.number(0, 40, unit: 4)
                    ))
                }
            }
        }
    }

    private func bits(_ value: Float) -> UInt32 { value.isNaN ? 1 : value.bitPattern }

    func testDistances() {
        forEachPlace { path, place in
            let outline = PathOutline(path)
            var toRect = Float.infinity
            var toPoint = Float.infinity
            let point = LayoutPoint(place.x, place.y)
            for (a, b) in zip(path, path.dropFirst()) {
                let rectDistance = LabelPlacement.segmentRectDistance(a, b, place)
                if rectDistance < toRect { toRect = rectDistance }
                let pointDistance = LabelPlacement.pointSegmentDistance(point, a, b)
                if pointDistance < toPoint { toPoint = pointDistance }
            }
            XCTAssertEqual(bits(outline.distance(to: place)), bits(toRect))
            XCTAssertEqual(bits(outline.distance(to: point)), bits(toPoint.isFinite ? toPoint : 0))
        }
    }

    /// The nearest segment is the one that is found when each segment is a path.
    func testTheNearestAnchorIsThatOfTheNearestSegment() {
        forEachPlace { path, place in
            let point = LayoutPoint(place.x, place.y)
            var nearest: LabelPlacement.PathAnchor?
            var least = Float.infinity
            for (a, b) in zip(path, path.dropFirst()) {
                guard let anchor = PathOutline([a, b]).nearestAnchor(to: point) else { continue }
                let dx = point.x - anchor.x
                let dy = point.y - anchor.y
                if dx * dx + dy * dy < least {
                    least = dx * dx + dy * dy
                    nearest = anchor
                }
            }
            XCTAssertEqual(PathOutline(path).nearestAnchor(to: point), nearest)
        }
    }

    /// Paths of more than 64 segments are searched in full.
    func testALongPath() {
        let path = (0..<200).map { LayoutPoint(Float($0) * 10, Float($0 % 2) * 10) }
        let outline = PathOutline(path)
        XCTAssertEqual(outline.distance(to: LayoutRect(1978, -30, 5, 5)), 25)
        XCTAssertEqual(outline.distance(to: LayoutPoint(1990, 13)), 3)
        XCTAssertEqual(outline.pose(of: LayoutPoint(1990, 10))?.along ?? 0, 1, accuracy: 1e-5)
    }
}
