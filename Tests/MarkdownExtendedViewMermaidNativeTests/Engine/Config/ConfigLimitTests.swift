// ConfigLimitTests.swift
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

final class ConfigLimitTests: XCTestCase {

    private func config(_ directive: String) throws -> MermaidConfig {
        var config = MermaidConfig()
        InitDirectiveSettings.apply(try JSON5Reader.value(from: ScalarText(directive)), to: &config)
        config.clampToLimits()
        return config
    }

    func testDefaultSettingsAreWithinTheLimits() {
        for theme in [Theme.modern, .mermaidDefault] {
            var config = MermaidConfig(theme: theme)
            config.clampToLimits()
            XCTAssertEqual(config, MermaidConfig(theme: theme))
        }
    }

    func testPassesAreLimited() throws {
        XCTAssertEqual(try config("{flowchart: {orderPasses: 50}}").layout.flowchart.orderPasses, 50)
        XCTAssertEqual(try config("{flowchart: {orderPasses: 51}}").layout.flowchart.orderPasses, 50)
        XCTAssertEqual(try config("{flowchart: {orderPasses: 1e19}}").layout.flowchart.orderPasses, 50)
        XCTAssertEqual(try config("{flowchart: {orderPasses: 0}}").layout.flowchart.orderPasses, 0)
    }

    func testFontSizeIsLimited() throws {
        XCTAssertEqual(try config("{themeVariables: {fontSize: 96}}").theme.fontSize, 96)
        XCTAssertEqual(try config("{themeVariables: {fontSize: 1000}}").theme.fontSize, 96)
        XCTAssertEqual(try config("{themeVariables: {fontSize: 1e300}}").theme.fontSize, 96)
        XCTAssertEqual(try config("{themeVariables: {fontSize: -5}}").theme.fontSize, 0)
    }

    func testDistancesAreLimited() throws {
        for key in ["nodeSpacing", "rankSpacing", "portPadRatio", "portPadMin", "portPadMax", "portSideBias"] {
            for (written, expected) in [
                ("250", 250), ("-3", -3), ("1e20", 1_000_000), ("-1e20", -1_000_000), ("1e300", 1_000_000),
            ] as [(String, Float)] {
                let layout = try config("{flowchart: {\(key): \(written)}}").layout
                let value: Float
                switch key {
                case "nodeSpacing": value = layout.nodeSpacing
                case "rankSpacing": value = layout.rankSpacing
                case "portPadRatio": value = layout.flowchart.portPadRatio
                case "portPadMin": value = layout.flowchart.portPadMin
                case "portPadMax": value = layout.flowchart.portPadMax
                default: value = layout.flowchart.portSideBias
                }
                XCTAssertEqual(value, expected, "\(key): \(written)")
            }
        }
    }
}
