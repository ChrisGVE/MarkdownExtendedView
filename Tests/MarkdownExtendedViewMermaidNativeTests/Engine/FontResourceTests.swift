// FontResourceTests.swift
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

import CoreText
import CryptoKit
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// The font file in the repository, and the constant generated from it.
final class FontResourceTests: XCTestCase {

    /// The sources are read by path: the target neither compiles nor bundles them.
    private let fontsFolder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appendingPathComponent(
            "../../../Sources/MarkdownExtendedViewMermaidNative/Engine/Fonts"
        )
        .standardizedFileURL

    private func fontFile() throws -> Data {
        try Data(contentsOf: fontsFolder.appendingPathComponent("DejaVuSans-subset.ttf"))
    }

    /// The digest is that of the font embedded in the Rust renderer.
    func testFontFileIsTheOneTheRustRendererEmbeds() throws {
        let digest = SHA256.hash(data: try fontFile())
        XCTAssertEqual(
            digest.map { String(format: "%02x", $0) }.joined(),
            "ded7c848c8f4b299552e3d2768765f85478992292de64c656587afbb5c7f4cf6"
        )
    }

    func testEmbeddedBytesEqualTheFontFile() throws {
        XCTAssertTrue(
            try EmbeddedFont.bytes() == [UInt8](try fontFile()),
            "run scripts/generate-embedded-font.sh"
        )
    }

    func testFontAdvertisesItsFamilyName() throws {
        let data = Data(try EmbeddedFont.bytes()) as CFData
        let descriptor = try XCTUnwrap(CTFontManagerCreateFontDescriptorFromData(data))
        XCTAssertEqual(
            CTFontDescriptorCopyAttribute(descriptor, kCTFontFamilyNameAttribute) as? String,
            EmbeddedFont.familyName
        )
    }

    func testFontStaysUnderItsSizeCap() throws {
        XCTAssertLessThanOrEqual(try EmbeddedFont.bytes().count, 400 * 1024)
    }

    func testLicenceIsNextToTheFont() throws {
        let licence = try String(
            contentsOf: fontsFolder.appendingPathComponent("DejaVu-LICENSE.txt"), encoding: .utf8
        )
        XCTAssertTrue(licence.contains("Bitstream Vera"))
    }
}
