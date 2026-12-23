// ParserCancellationTests.swift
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

final class ParserCancellationTests: XCTestCase {
    /// A long source takes time to read, which must end when the task is cancelled.
    func testEveryParserStopsWhenCancelled() async {
        for source in [
            "flowchart LR\nA --> B", "classDiagram\nA --> B", "stateDiagram-v2\nA --> B",
            "erDiagram\nA ||--o{ B : has",
        ] {
            let result = await Task {
                withUnsafeCurrentTask { $0?.cancel() }
                return try MermaidParser.parse(source)
            }.result
            XCTAssertThrowsError(try result.get(), source) {
                XCTAssertTrue($0 is CancellationError, "\(source): \($0)")
            }
        }
    }
}
