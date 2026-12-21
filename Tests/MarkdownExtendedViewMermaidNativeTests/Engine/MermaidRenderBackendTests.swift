// MermaidRenderBackendTests.swift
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

final class MermaidRenderBackendTests: XCTestCase {

    // MARK: - Selection

    func testSwiftCanAlwaysBeSelected() {
        XCTAssertTrue(MermaidBackendSelector.backend(for: ["MEV_MERMAID_BACKEND": "swift"]) is SwiftRenderBackend)
    }

    func testDefaultBackend() {
        for environment in [[:], ["MEV_MERMAID_BACKEND": "ffi"], ["MEV_MERMAID_BACKEND": "other"]] {
            let backend = MermaidBackendSelector.backend(for: environment)
            #if canImport(Cmmdr)
            XCTAssertTrue(backend is FFIRenderBackend, "\(environment)")
            #else
            XCTAssertTrue(backend is SwiftRenderBackend, "\(environment)")
            #endif
        }
    }

    // MARK: - Swift backend

    func testSwiftBackendReportsUndrawnKindsAsUnsupported() {
        let backend = SwiftRenderBackend()
        XCTAssertFalse(backend.version.isEmpty)
        for format in [MermaidDisplayFormat.vectorSVG, .rasterPNG] {
            let result = backend.render(code: "sankey-beta\nA,B,1", format: format, options: MermaidRenderOptions())
            guard case .unsupported = result else {
                return XCTFail("expected .unsupported, got \(result)")
            }
        }
    }
}
