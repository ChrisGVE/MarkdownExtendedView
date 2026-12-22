// InitDirectiveFilterTests.swift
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

/// Hostile text in a directive must not be able to leave the attribute or the
/// style rule it is written into.
final class InitDirectiveFilterTests: XCTestCase {

    /// Every kind of character that either context refuses, between two letters.
    private let hostile = "a\"'<>\\`{;}\u{0}\u{1F}\u{7F}\u{9F}z"

    func testColorsLoseTheCharactersThatEndAnAttribute() {
        let colors = [
            "primaryColor", "primaryTextColor", "primaryBorderColor", "lineColor", "secondaryColor", "tertiaryColor",
            "edgeLabelBackground", "clusterBkg", "clusterBorder", "background", "actorBkg", "actorBorder", "actorLine",
            "noteBkg", "noteBorderColor", "activationBkgColor", "activationBorderColor",
        ]
        let before = SettingsFields(of: MermaidConfig())
        for key in colors {
            let after = SettingsFields(of: apply(["themeVariables": .object([key: .string(hostile)])]))
            let changed = after.differences(from: before)
            XCTAssertFalse(changed.isEmpty, key)
            for path in changed {
                XCTAssertEqual(after.fields[path], .other("a{;}z"), "\(key) at \(path)")
            }
        }
    }

    func testFontFamilyAlsoLosesTheCharactersThatEndAStyleRule() {
        let config = apply(["themeVariables": .object(["fontFamily": .string(hostile)])])
        XCTAssertEqual(config.theme.fontFamily, "az")

        let injection = JSONValue.string("x;}</style><foreignObject>")
        let injected = apply(["themeVariables": .object(["fontFamily": injection])])
        XCTAssertEqual(injected.theme.fontFamily, "x/styleforeignObject")
    }

    func testLayoutAlgorithmIsFiltered() {
        let config = apply(["mindmap": .object(["layoutAlgorithm": .string(hostile)])])
        XCTAssertEqual(config.layout.mindmap.layoutAlgorithm, "a{;}z")
    }

    func testBackgroundAndTagBorderReceiveTheFilteredText() {
        let config = apply([
            "themeVariables": .object(["background": .string("red\"x"), "primaryBorderColor": .string("blue'y")]),
        ])
        XCTAssertEqual(config.render.background, "redx")
        XCTAssertEqual(config.theme.gitTagLabelBorder, "bluey")
    }

    /// The names of palettes are compared, not copied, so they are not filtered.
    func testPaletteNameWithRefusedCharactersIsUnknown() {
        XCTAssertEqual(apply(["theme": .string("modern'")]), MermaidConfig())
    }

    /// The quotes in the built-in font lists are trusted.
    func testBuiltInValuesAreNotFiltered() {
        XCTAssertEqual(apply(["theme": .string("modern")]).theme, .modern)
        XCTAssertTrue(Theme.modern.fontFamily.contains("\""))
    }

    private func apply(_ settings: [String: JSONValue]) -> MermaidConfig {
        InitDirectiveSettingsTests.applying(.object(settings), to: MermaidConfig())
    }
}
