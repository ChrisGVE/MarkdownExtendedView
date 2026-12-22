// GeneratedLabelPlacementTests.swift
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

/// Compares the label places in 16 generated charts with those of the method that
/// judges every candidate in full against all obstacles.
///
/// That method was the direct translation of the Rust renderer. It is too slow to be
/// kept, so its results are recorded here as one `PointDigest` for each chart, over the
/// places of the labels of all edges. Different digests mean different places; to find
/// out where, compare with the version of the placement before this test was added.
final class GeneratedLabelPlacementTests: XCTestCase {
    func testThePlacesAreTheSameAsThoseOfAFullSearch() throws {
        XCTAssertEqual(Self.digests.count, 16)
        for (seed, digest) in Self.digests.enumerated() {
            var (layout, fontSize) = GeneratedLayout(seed: seed).withLabels(seed: seed)
            try LabelPlacement.resolveAllLabelPositions(
                in: &layout, theme: .plain(fontSize: fontSize), config: LayoutConfig()
            )
            var places = PointDigest()
            for edge in layout.edges {
                places.add(edge.labelAnchor)
                places.add(edge.startLabelAnchor)
                places.add(edge.endLabelAnchor)
            }
            XCTAssertEqual(places.value, digest, "seed \(seed)")
        }
    }

    /// For the seeds from 0.
    private static let digests: [UInt64] = [
        0x751B01AB1CAC7F59, 0x1DE911A4586743B1, 0x344C41D233ABC705, 0xEE16525AFE1B1292,
        0x06B12250F0E7DEE9, 0x92628C7D642A648F, 0xCDB80727ABAAF877, 0xCBF29CE484222325,
        0x8C5032372ADF77AC, 0x4D1B3F7F9DC561FB, 0x5BED9577F099EFD0, 0x9BBF75C64A36B0A6,
        0x83C3B3AB5FEB40FB, 0x805B99D29F93F513, 0xBF3FA4185D48C59C, 0xE547F9A6C7E9C379,
    ]
}
