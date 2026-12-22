// PaletteTests.swift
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

/// Checks every field of the built-in palettes, in both directions.
final class PaletteTests: XCTestCase {

    func testModernPaletteMatchesRust() throws {
        XCTAssertEqual(SettingsFields(of: Theme.modern), try SettingsFields(json: PaletteGolden.modern))
    }

    func testMermaidDefaultPaletteMatchesRust() throws {
        XCTAssertEqual(SettingsFields(of: Theme.mermaidDefault), try SettingsFields(json: PaletteGolden.mermaidDefault))
    }

    func testListsHaveTheLengthsTheRendererIndexes() {
        for theme in [Theme.modern, .mermaidDefault] {
            XCTAssertEqual(theme.gitColors.count, 8)
            XCTAssertEqual(theme.gitInvColors.count, 8)
            XCTAssertEqual(theme.gitBranchLabelColors.count, 8)
            XCTAssertEqual(theme.pieColors.count, 12)
        }
    }
}
