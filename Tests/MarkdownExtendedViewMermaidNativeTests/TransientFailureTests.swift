// TransientFailureTests.swift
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

final class TransientFailureTests: XCTestCase {

    /// The prebuilt renderer gives no result when it finds no memory. That can be different
    /// at the next try.
    func testFailedAllocationIsNotCached() {
        let cache = MermaidRenderCache()
        let key = MermaidCacheKey(source: "flowchart LR\nA-->B", options: nil, format: .vectorSVG)
        cache.set(key, .renderError(message: "renderer returned a null result"))
        XCTAssertNil(cache.get(key))
        cache.set(key, .renderError(message: "diagram too large"))
        XCTAssertNotNil(cache.get(key))
    }
}
