// JSON5ReaderTests.swift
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

final class JSON5ReaderTests: XCTestCase {

    private struct Recording: Decodable {
        var text: String
        /// `ok` and the value in the format of `GraphDump`, or `error` and the message.
        var result: String
    }

    private func result(of text: String) -> String {
        do {
            return "ok \(GraphDump.value(try JSON5Reader.value(from: ScalarText(text))))"
        } catch {
            return "error \(error)"
        }
    }

    /// The results were recorded from the library that the Rust renderer reads
    /// directives with.
    func testValuesAndMessages() throws {
        let recordings = try ParserFixtures.decode([Recording].self, "json5-values")
        XCTAssertGreaterThan(recordings.count, 200)
        for recording in recordings {
            XCTAssertEqual(result(of: recording.text), recording.result, recording.text.debugDescription)
        }
    }

    func testDeepNestingIsAnError() throws {
        func nested(_ depth: Int) -> String {
            String(repeating: "[", count: depth) + String(repeating: "]", count: depth)
        }
        XCTAssertNoThrow(try JSON5Reader.value(from: ScalarText(nested(JSON5Reader.maxDepth))))
        for depth in [JSON5Reader.maxDepth + 1, 100_000] {
            XCTAssertTrue(result(of: nested(depth)).hasPrefix("error recursion limit exceeded"))
        }
    }
}
