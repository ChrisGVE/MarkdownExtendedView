// MermaidCacheKeyTests.swift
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

/// The cache key must tell apart any two renders whose results can differ.
final class MermaidCacheKeyTests: XCTestCase {

    private let source = "flowchart LR\nA-->B"

    /// For each option, a value that differs from the default.
    private let changes: [(option: String, change: (inout MermaidRenderOptions) -> Void)] = [
        ("baseTheme", { $0.baseTheme = .mermaidDefault }),
        ("colorOverrideMask", { $0.colorOverrideMask = .accent }),
        ("backgroundRGBA", { $0.backgroundRGBA = 1 }),
        ("foregroundRGBA", { $0.foregroundRGBA = 1 }),
        ("accentRGBA", { $0.accentRGBA = 1 }),
        ("nodeSpacing", { $0.nodeSpacing = 80 }),
        ("rankSpacing", { $0.rankSpacing = 80 }),
        ("preferredAspectWidth", { $0.preferredAspectWidth = 16 }),
        ("preferredAspectHeight", { $0.preferredAspectHeight = 9 }),
        ("maxSourceBytes", { $0.maxSourceBytes = 16 }),
        ("maxNodes", { $0.maxNodes = 1 }),
        ("timeoutMilliseconds", { $0.timeoutMilliseconds = 1 }),
    ]

    private func key(_ options: MermaidRenderOptions?) -> MermaidCacheKey {
        MermaidCacheKey(source: source, options: options, format: .vectorSVG)
    }

    func testEveryOptionIsPartOfTheKey() {
        for (option, change) in changes {
            var options = MermaidRenderOptions()
            change(&options)
            XCTAssertNotEqual(key(options), key(MermaidRenderOptions()), "\(option) is not part of the key")
        }
    }

    /// Fails when an option is added to `MermaidRenderOptions` but not to `changes`.
    func testEveryOptionIsCovered() {
        let options = Mirror(reflecting: MermaidRenderOptions()).children.compactMap(\.label)
        XCTAssertEqual(options.sorted(), changes.map(\.option).sorted())
    }

    func testRendersThatDifferOnlyInNodeCapDoNotShareAnEntry() {
        let cache = MermaidRenderCache()
        cache.set(key(MermaidRenderOptions(maxNodes: 1)), .renderError(message: "too large"))
        XCTAssertNil(cache.get(key(MermaidRenderOptions())))
    }

    func testMissingOptionsEqualDefaultOptions() {
        XCTAssertEqual(key(nil), key(MermaidRenderOptions()))
        XCTAssertEqual(key(nil).hashValue, key(MermaidRenderOptions()).hashValue)
    }

    func testPropertiesReportTheOptions() {
        let options = MermaidRenderOptions(
            baseTheme: .mermaidDefault,
            colorOverrideMask: [.background, .accent],
            backgroundRGBA: 1,
            foregroundRGBA: 2,
            accentRGBA: 3,
            nodeSpacing: 4,
            rankSpacing: 5
        )
        let key = MermaidCacheKey(source: source, options: options, format: .rasterPNG)
        XCTAssertEqual(key.source, source)
        XCTAssertEqual(key.format, .rasterPNG)
        XCTAssertEqual(key.baseTheme, 1)
        XCTAssertEqual(key.colorOverrideMask, 0b101)
        XCTAssertEqual(key.backgroundRGBA, 1)
        XCTAssertEqual(key.foregroundRGBA, 2)
        XCTAssertEqual(key.accentRGBA, 3)
        XCTAssertEqual(key.nodeSpacing, 4)
        XCTAssertEqual(key.rankSpacing, 5)
    }
}
