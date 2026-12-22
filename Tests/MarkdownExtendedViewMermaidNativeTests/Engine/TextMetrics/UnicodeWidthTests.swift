// UnicodeWidthTests.swift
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

/// The first nine tests are those of the Rust renderer.
final class UnicodeWidthTests: XCTestCase {

    /// Asserts the kind and the end of the cluster at the start of `text`.
    private func assertCluster(
        _ text: String, is width: UnicodeWidth.Cluster, end: Int? = nil,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let scalars = Array(text.unicodeScalars)
        let cluster = UnicodeWidth.cluster(in: scalars, at: 0)
        XCTAssertEqual(cluster?.width, width, file: file, line: line)
        XCTAssertEqual(cluster?.end, end ?? scalars.count, file: file, line: line)
    }

    func testKeycapSequenceIsWide() {
        assertCluster("1\u{FE0F}\u{20E3}", is: .wide)
    }

    func testKeycapWithoutVariationSelectorIsWide() {
        assertCluster("1\u{20E3}", is: .wide)
    }

    func testRegionalIndicatorPairIsWide() {
        assertCluster("\u{1F1E8}\u{1F1F3}", is: .wide, end: 2)
    }

    func testJoinedFamilyIsASingleWideCluster() {
        assertCluster(
            "\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}\u{200D}\u{1F466}", is: .wide
        )
    }

    func testSkinToneExtendsTheCluster() {
        assertCluster("\u{1F44D}\u{1F3FD}", is: .wide)
    }

    func testStandaloneJoinerIsZeroWidth() {
        assertCluster("\u{200D}", is: .zeroWidth, end: 1)
    }

    func testStandaloneVariationSelectorIsZeroWidth() {
        assertCluster("\u{FE0F}", is: .zeroWidth, end: 1)
    }

    func testASCIIIsNoCluster() {
        XCTAssertNil(UnicodeWidth.cluster(in: ["a"], at: 0))
    }

    func testCJKIsNoCluster() {
        XCTAssertNil(UnicodeWidth.cluster(in: ["中"], at: 0))
    }

    func testIndexOutsideTheTextIsNoCluster() {
        XCTAssertNil(UnicodeWidth.cluster(in: [], at: 0))
        XCTAssertNil(UnicodeWidth.cluster(in: ["\u{1F44D}"], at: 1))
    }

    /// A lone skin tone lies in the range of pictures, which is tried first.
    func testLoneSkinToneIsWide() {
        assertCluster("\u{1F3FD}", is: .wide, end: 1)
    }

    /// The flag rule needs two letters; a third one starts afresh.
    func testThirdRegionalIndicatorIsNotPartOfTheFlag() {
        assertCluster("\u{1F1E8}\u{1F1F3}\u{1F1EB}", is: .wide, end: 2)
    }

    func testKeycapStarterWithoutKeycapIsNoCluster() {
        for text in ["1", "1\u{FE0F}", "#a", "*"] {
            XCTAssertNil(UnicodeWidth.cluster(in: Array(text.unicodeScalars), at: 0), text)
        }
    }
}
