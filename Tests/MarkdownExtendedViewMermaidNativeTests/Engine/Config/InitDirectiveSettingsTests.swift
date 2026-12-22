// InitDirectiveSettingsTests.swift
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

final class InitDirectiveSettingsTests: XCTestCase {

    // MARK: - Against the Rust renderer

    func testWholeConfigurationMatchesRust() throws {
        let lines = InitDirectiveGolden.cases.split(separator: "\n")
        XCTAssertGreaterThan(lines.count, 100)
        for line in lines {
            let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
            let directive = try JSONValue(parsing: XCTUnwrap(object["directive"] as? String))
            let changes = try XCTUnwrap(object["changes"] as? [String: String])
            let start = MermaidConfig(theme: object["base"] as? String == "modern" ? .modern : .mermaidDefault)

            let expected = try SettingsFields(of: start).applying(changes)
            let actual = SettingsFields(of: Self.applying(directive, to: start))
            XCTAssertEqual(actual, expected, "\(line)\ndiffers at \(actual.differences(from: expected))")
        }
    }

    // MARK: - Numbers that JSON text cannot carry

    func testInfinityAndNotANumberAreIgnored() {
        for number in [Double.infinity, -.infinity, .nan] {
            let value = JSONValue.number(number)
            let directive = JSONValue.object([
                "themeVariables": .object(["fontSize": value]),
                "preferredAspectRatio": value,
                "flowchart": .object([
                    "nodeSpacing": value, "rankSpacing": value, "orderPasses": value,
                    "portPadRatio": value, "portPadMin": value, "portPadMax": value, "portSideBias": value,
                ]),
            ])
            XCTAssertEqual(Self.applying(directive, to: MermaidConfig()), MermaidConfig())
        }
    }

    func testPassCountIsAWholeNumberFromZero() {
        XCTAssertEqual(JSONValue.number(0).unsignedInteger, 0)
        XCTAssertEqual(JSONValue.number(7).unsignedInteger, 7)
        XCTAssertNil(JSONValue.number(-0.0).unsignedInteger)
        XCTAssertNil(JSONValue.number(-1).unsignedInteger)
        XCTAssertNil(JSONValue.number(6.5).unsignedInteger)
        XCTAssertNil(JSONValue.number(0x1p64).unsignedInteger)
        XCTAssertEqual(JSONValue.number(0x1p63).unsignedInteger, .max)
        XCTAssertNil(JSONValue.string("7").unsignedInteger)
    }

    // MARK: - Settings outside the supported set

    /// The Rust renderer applies these. They are left out here, and must neither
    /// fail nor change anything.
    func testUnsupportedSettingsAreIgnored() throws {
        let directive = try JSONValue(parsing: """
        {"themeVariables": {"textColor": "#111111", "git0": "#111111", "gitInv0": "#111111",
          "gitBranchLabel0": "#111111", "commitLabelColor": "#111111", "tagLabelBorder": "#111111"},
         "timeline": {"defaultDirection": "TD"}, "c4": {"width": 1},
         "gitGraph": {"commitStep": 1, "showBranches": false, "branchDasharray": "9"}}
        """)
        XCTAssertEqual(Self.applying(directive, to: MermaidConfig()), MermaidConfig())
    }

    // MARK: - Starting settings

    func testDefaultSettingsUseTheClassicPalette() {
        let config = MermaidConfig()
        XCTAssertEqual(config.theme, .mermaidDefault)
        XCTAssertEqual(config.layout, LayoutConfig())
        XCTAssertEqual(config.render, RenderConfig(width: 1200, height: 800, background: "#FFFFFF"))
    }

    static func applying(_ directive: JSONValue, to config: MermaidConfig) -> MermaidConfig {
        var config = config
        InitDirectiveSettings.apply(directive, to: &config)
        return config
    }
}

extension JSONValue {
    /// Parse strict JSON with Foundation, independently of the engine's parser.
    init(parsing text: String) throws {
        self.init(try JSONSerialization.jsonObject(with: Data(text.utf8), options: .fragmentsAllowed))
    }

    private init(_ value: Any) {
        switch value {
        case let value as String: self = .string(value)
        case let value as [Any]: self = .array(value.map(JSONValue.init))
        case let value as [String: Any]: self = .object(value.mapValues(JSONValue.init))
        case let value as NSNumber where CFGetTypeID(value) == CFBooleanGetTypeID(): self = .bool(value.boolValue)
        case let value as NSNumber: self = .number(value.doubleValue)
        default: self = .null
        }
    }
}
