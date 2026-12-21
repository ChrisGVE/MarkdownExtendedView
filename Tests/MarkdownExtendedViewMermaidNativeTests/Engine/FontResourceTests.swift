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

import CryptoKit
import XCTest

@testable import MarkdownExtendedViewMermaidNative

final class FontResourceTests: XCTestCase {

    /// The digest is that of the font embedded in the Rust renderer.
    func testBundledFontIsTheOneTheRustRendererEmbeds() throws {
        let url = try XCTUnwrap(Bundle.module.url(
            forResource: "DejaVuSans-subset", withExtension: "ttf", subdirectory: "Fonts"
        ))
        let digest = SHA256.hash(data: try Data(contentsOf: url))
        XCTAssertEqual(
            digest.map { String(format: "%02x", $0) }.joined(),
            "ded7c848c8f4b299552e3d2768765f85478992292de64c656587afbb5c7f4cf6"
        )
        XCTAssertNotNil(Bundle.module.url(
            forResource: "DejaVu-LICENSE", withExtension: "txt", subdirectory: "Fonts"
        ), "the font must ship with its licence")
    }
}
