// FFIRenderBackendTests.swift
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

#if canImport(Cmmdr)
import Cmmdr
import XCTest

@testable import MarkdownExtendedViewMermaidNative

final class FFIRenderBackendTests: XCTestCase {

    func testEveryOptionReachesItsCField() {
        let options = MermaidRenderOptions(
            baseTheme: .mermaidDefault,
            colorOverrideMask: [.background, .accent],
            backgroundRGBA: 1,
            foregroundRGBA: 2,
            accentRGBA: 3,
            nodeSpacing: 4,
            rankSpacing: 5,
            preferredAspectWidth: 6,
            preferredAspectHeight: 7,
            maxSourceBytes: 8,
            maxNodes: 9,
            timeoutMilliseconds: 10
        )
        let cOptions = FFIRenderBackend.mmdrOptions(from: options)
        XCTAssertEqual(cOptions.abi_version, UInt32(MMDR_ABI_VERSION))
        XCTAssertEqual(cOptions.struct_size, UInt32(MemoryLayout<MmdrOptions>.size))
        XCTAssertEqual(cOptions.base_theme, 1)
        XCTAssertEqual(cOptions.color_override_mask, UInt32(MASK_BACKGROUND | MASK_ACCENT))
        XCTAssertEqual(cOptions.background_rgba, 1)
        XCTAssertEqual(cOptions.foreground_rgba, 2)
        XCTAssertEqual(cOptions.accent_rgba, 3)
        XCTAssertEqual(cOptions.node_spacing, 4)
        XCTAssertEqual(cOptions.rank_spacing, 5)
        XCTAssertEqual(cOptions.preferred_aspect_w, 6)
        XCTAssertEqual(cOptions.preferred_aspect_h, 7)
        XCTAssertEqual(cOptions.max_source_bytes, 8)
        XCTAssertEqual(cOptions.max_nodes, 9)
        XCTAssertEqual(cOptions.timeout_ms, 10)
    }

    func testMaskBitsMatchTheCHeader() {
        XCTAssertEqual(MermaidRenderOptions.ColorOverrideMask.background.rawValue, UInt32(MASK_BACKGROUND))
        XCTAssertEqual(MermaidRenderOptions.ColorOverrideMask.foreground.rawValue, UInt32(MASK_FOREGROUND))
        XCTAssertEqual(MermaidRenderOptions.ColorOverrideMask.accent.rawValue, UInt32(MASK_ACCENT))
    }
}
#endif
