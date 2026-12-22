// CandidateCentersTests.swift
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

final class CandidateCentersTests: XCTestCase {
    /// A place is left out when it is close to any of those before it.
    func testPlacesAreKeptAsInAPlainComparison() {
        let box = LabelPlacement.LabelBox(width: 0, height: 0, padding: EdgeLabelPadding(x: 0, y: 0))
        for seed in 0..<8 {
            var numbers = RepeatableNumbers(seed: seed)
            let scale: Float = numbers.pick([1, 0.1, 1e4, 1e11])
            var candidates = LabelPlacement.CandidateCenters(box: box, bounds: nil)
            var expected: [LayoutPoint] = []
            for _ in 0..<600 {
                var center = LayoutPoint(
                    numbers.number(-9, 9, unit: 0.35) * scale, numbers.number(-9, 9, unit: 0.35) * scale
                )
                if numbers.chance(2) { center.x = numbers.pick([.nan, .infinity, -.infinity]) }
                candidates.add(center)
                let isKnown = expected.contains {
                    abs($0.x - center.x) <= 0.35 && abs($0.y - center.y) <= 0.35
                }
                if !isKnown { expected.append(center) }
            }
            XCTAssertEqual(
                candidates.centers.map { [$0.x.bitPattern, $0.y.bitPattern] },
                expected.map { [$0.x.bitPattern, $0.y.bitPattern] }
            )
        }
    }
}
