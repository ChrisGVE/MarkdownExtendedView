// SubgraphGapLayoutTests.swift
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

final class SubgraphGapLayoutTests: XCTestCase {
    /// The last steps of a layout move groups, which can bring two of them too close
    /// together. The space between them is then made a second time.
    func testGroupsAreMovedApartAgain() throws {
        let recordings = try LayoutRecordings.load("groups")
        XCTAssertFalse(recordings.isEmpty)
        for recording in recordings {
            let expected = try XCTUnwrap(recording.layout, recording.name).layout()
            XCTAssertEqual(try recording.computedLayout(), expected, recording.name)
        }
    }
}
