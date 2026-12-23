// RectIndexTests.swift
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

final class RectIndexTests: XCTestCase {
    private func rects(seed: Int) -> [LayoutRect] {
        var numbers = RepeatableNumbers(seed: seed)
        let scale: Float = numbers.pick([1, 1, 1, 1e5, 1e12])
        return (0..<numbers.pick([0, 1, 5, 63, 64, 65, 200])).map { _ in
            if numbers.chance(3) { return LayoutRect(.nan, 1, 5, 5) }
            if numbers.chance(3) { return LayoutRect(-.infinity, 1, .infinity, 5) }
            return LayoutRect(
                numbers.number(-400, 900, unit: 10) * scale, numbers.number(-400, 900, unit: 10) * scale,
                numbers.number(-20, 200, unit: 10) * scale, numbers.number(0, 80, unit: 10) * scale
            )
        }
    }

    private func touch(_ a: LayoutRect, _ b: LayoutRect, within distance: Float) -> Bool {
        a.x <= b.x + b.width + distance && b.x <= a.x + a.width + distance
            && a.y <= b.y + b.height + distance && b.y <= a.y + a.height + distance
    }

    /// Everything near is found, in ascending order, whatever was changed before.
    func testNoRectangleNearbyIsMissed() {
        for seed in 0..<20 {
            let rects = rects(seed: seed)
            var index = RectIndex(Array(rects.prefix(rects.count / 2)))
            for rect in rects.dropFirst(rects.count / 2) { index.append(rect) }
            if !rects.isEmpty {
                index.replace(at: 0, with: LayoutRect(5000, 5000, 1, 1))
                index.replace(at: 0, with: rects[0])
            }
            for query in rects + self.rects(seed: seed + 1000).prefix(20) {
                for distance: Float in [0, 24] {
                    var found: [Int] = []
                    index.forEach(near: query, within: distance) { found.append($0) }
                    XCTAssertEqual(found, found.sorted())
                    let missing = rects.indices.filter {
                        touch(rects[$0], query, within: distance) && !found.contains($0)
                    }
                    XCTAssertEqual(missing, [], "seed \(seed)")
                }
            }
        }
    }

    func testRectanglesFarAwayAreNotVisited() {
        let index = RectIndex((0..<100).map { LayoutRect(Float($0) * 100, 0, 20, 20) })
        var found: [Int] = []
        index.forEach(near: LayoutRect(5000, 0, 20, 20)) { found.append($0) }
        XCTAssertEqual(found, [50])
    }
}
