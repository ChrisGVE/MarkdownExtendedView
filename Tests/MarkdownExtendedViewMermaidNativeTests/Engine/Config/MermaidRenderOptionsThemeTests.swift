// MermaidRenderOptionsThemeTests.swift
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

final class MermaidRenderOptionsThemeTests: XCTestCase {

    func testThemeAndLayoutMatchTheRustWrapper() throws {
        let lines = RenderOptionsGolden.cases.split(separator: "\n")
        XCTAssertEqual(lines.count, 20)
        for line in lines {
            let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
            let options = try Self.options(from: object)
            let base = MermaidConfig(theme: options.baseTheme == .modern ? .modern : .mermaidDefault)
            var changes = try XCTUnwrap(object["changes"] as? [String: String])
            // The wrapper has no separate picture background; it paints the theme's.
            changes["render.background"] = changes["theme.background"]

            let expected = try SettingsFields(of: base).applying(changes)
            let actual = SettingsFields(of: options.config)
            XCTAssertEqual(actual, expected, "\(line)\ndiffers at \(actual.differences(from: expected))")
        }
    }

    func testDefaultOptionsUseTheModernPalette() {
        XCTAssertEqual(MermaidRenderOptions().config, MermaidConfig(theme: .modern))
    }

    private static func options(from object: [String: Any]) throws -> MermaidRenderOptions {
        let mask = try XCTUnwrap(object["mask"] as? NSNumber).uint32Value
        let base = try XCTUnwrap(object["base"] as? NSNumber).int32Value
        let colors = try XCTUnwrap(object["colors"] as? [NSNumber]).map(\.uint32Value)
        let sizes = try XCTUnwrap(object["sizes"] as? [String]).map { try XCTUnwrap(Float($0)) }
        return MermaidRenderOptions(
            baseTheme: try XCTUnwrap(MermaidRenderOptions.BaseTheme(rawValue: base)),
            colorOverrideMask: .init(rawValue: mask),
            backgroundRGBA: colors[0],
            foregroundRGBA: colors[1],
            accentRGBA: colors[2],
            nodeSpacing: sizes[0],
            rankSpacing: sizes[1],
            preferredAspectWidth: sizes[2],
            preferredAspectHeight: sizes[3]
        )
    }
}
