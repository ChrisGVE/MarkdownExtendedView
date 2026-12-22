// InjectionFilterTests.swift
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

final class InjectionFilterTests: XCTestCase {
    func testAttributeValueCannotEndItsAttribute() {
        XCTAssertEqual(InjectionFilter.strip("x\" onload='a'<b>\\`", for: .attribute), "x onload=ab")
    }

    func testStyleValueCannotStartAnotherRule() {
        XCTAssertEqual(
            InjectionFilter.strip("serif; } .label { display:none; }</style>", for: .styleProperty),
            "serif  .label  display:none /style"
        )
    }

    func testRuleCharactersAreKeptInAttributes() {
        XCTAssertEqual(InjectionFilter.strip("a;{b}", for: .attribute), "a;{b}")
    }

    func testControlCharactersAreRemovedEvenBesideACombinedCharacter() {
        XCTAssertEqual(InjectionFilter.strip("a\u{0}b\r\n\u{7F}\u{85}c", for: .attribute), "abc")
        XCTAssertEqual(InjectionFilter.strip("a\"\u{301}b", for: .attribute), "a\u{301}b")
    }

    func testValidColoursAndClassNamesPassUnchanged() {
        for value in ["hsl(120deg 100% 50% / 0.5)", "#ff00aa", "クラス", "流程"] {
            XCTAssertEqual(InjectionFilter.strip(value, for: .attribute), value)
            XCTAssertEqual(InjectionFilter.strip(value, for: .styleProperty), value)
        }
    }
}
