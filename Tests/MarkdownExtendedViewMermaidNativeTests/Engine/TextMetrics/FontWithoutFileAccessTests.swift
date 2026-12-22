// FontWithoutFileAccessTests.swift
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

import Darwin
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// Text must be measurable where the app can open no file: the font is compiled in,
/// and neither the fonts nor the caches of the system are consulted.
final class FontWithoutFileAccessTests: XCTestCase {

    /// Runs `body` while the process may open no more files, which makes every
    /// attempt to open one fail.
    private func withoutFileAccess<Result>(_ body: () throws -> Result) throws -> Result {
        var saved = rlimit()
        XCTAssertEqual(getrlimit(RLIMIT_NOFILE, &saved), 0)
        var none = rlimit(rlim_cur: 0, rlim_max: saved.rlim_max)
        XCTAssertEqual(setrlimit(RLIMIT_NOFILE, &none), 0)
        defer { setrlimit(RLIMIT_NOFILE, &saved) }
        return try body()
    }

    func testFontLoadsAndMeasuresWithoutOpeningAFile() throws {
        let (descriptor, block, width) = try withoutFileAccess {
            // A measurer of its own, since the shared one may have its font already.
            let measurer = TextMeasurer()
            try measurer.prepare()
            return (
                open(#filePath, O_RDONLY),
                LayoutText.measureLabel(
                    "Hello World", theme: .plain(fontSize: 16), config: LayoutConfig()
                ),
                measurer.width(of: "Hello", fontSize: 2048, fontFamily: "Inter")
            )
        }
        XCTAssertEqual(descriptor, -1, "the limit must be in force for this test to count")
        XCTAssertEqual(width, 5191)
        XCTAssertEqual(block.lines, ["Hello World"])
    }

    func testWarmUpLeavesTheFontReady() throws {
        let backend = SwiftRenderBackend()
        backend.warmUp()
        backend.warmUp()
        XCTAssertNoThrow(try TextMeasurer.shared.prepare())
    }
}
