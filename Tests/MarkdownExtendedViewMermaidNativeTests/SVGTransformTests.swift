// SVGTransformTests.swift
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

final class SVGTransformTests: XCTestCase {

    /// Renderers write the direction of a line that is all but level as `-0.00`. It needs
    /// no cleaning, which would make a copy of the whole document.
    func testNegativeZeroIsLeftAsWritten() {
        for transform in ["rotate(-0.00)", "translate(1.50 -0.00) rotate(-0.0)"] {
            XCTAssertEqual(SVGNumberList.transform(transform), transform)
        }
    }

    func testOtherNumbersKeepTheirSign() {
        for transform in ["rotate(-10)", "rotate(-0.01) scale(-100.00)"] {
            XCTAssertEqual(SVGNumberList.transform(transform), transform)
        }
        XCTAssertEqual(SVGNumberList.transform("rotate( -5)"), "rotate(-5)")
    }
}
