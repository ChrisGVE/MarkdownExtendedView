// SVGDisplayCacheTests.swift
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

import os
import XCTest

@testable import MarkdownExtendedViewMermaidNative

final class SVGDisplayCacheTests: XCTestCase {

    /// Reading a document cannot be interrupted, but it does not hold up the caller.
    func testDeadlineDoesNotWaitForTheReader() async {
        let release = DispatchSemaphore(value: 0)
        let ended = expectation(description: "the reader ended")
        let isReleased = OSAllocatedUnfairLock(initialState: false)
        let cache = SVGDisplayCache()
        let key = MermaidCacheKey(source: "slow", options: nil, format: .vectorSVG)
        let document = await cache.load("<svg/>", for: key, timeoutSeconds: 0.05) { svg in
            // Ends by itself when the test fails, instead of blocking for ever.
            let wasReleased = release.wait(timeout: .now() + 10) == .success
            isReleased.withLock { $0 = wasReleased }
            ended.fulfill()
            return SVGDisplayDocument(svg: svg)
        }
        XCTAssertNil(document)
        release.signal()
        await fulfillment(of: [ended], timeout: 20)
        XCTAssertTrue(isReleased.withLock { $0 }, "the caller waited until the reader gave up")
        XCTAssertNil(cache.document(for: key))
    }
}
