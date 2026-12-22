// SVGMarkupTests.swift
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

final class SVGMarkupTests: XCTestCase {
    func testWritesNumbersInTheFormatOfTheirGap() throws {
        let markup: SVGMarkup = "\(1.2 as Float) \(1.255 as Float, .two) \(-0.0 as Float, .zero) \(42 as Int)"
        XCTAssertEqual(try markup.finished(), "1.2 1.25 -0 42")
    }

    func testEscapesTextAsRustDoes() throws {
        let texts = [
            "", "plain", "a & b < c > d \"e\" 'f'", "&amp; &lt;", "<<>>&&\"\"''",
            "日本語 ✓ 👩‍👩‍👧", "e\u{301}<\u{301}",
        ]
        let expected = try RenderGoldens.helpers()
        for (index, text) in texts.enumerated() {
            let markup: SVGMarkup = "\(text: text)"
            // Compare bytes: `==` takes some different spellings for the same text.
            XCTAssertEqual(Array(try markup.finished().utf8), expected["escape \(index)"].map { Array($0.utf8) })
        }
    }

    func testAttributeValueCannotLeaveItsAttribute() throws {
        for attack in [
            "x\" onload=\"alert(1)", "x' onload='alert(1)", "red\"/><script>alert(1)</script>",
            "red\\\" onclick=`x`", "red\u{0}\"\n onload=\"x", "&quot; onload=&quot;x",
        ] {
            let markup: SVGMarkup = "<rect fill=\"\(attribute: attack)\"/>"
            let root = try parse(markup.finished())
            XCTAssertEqual(root.name, "rect", attack)
            XCTAssertEqual(root.attributes.keys.sorted(), ["fill"], attack)
            XCTAssertEqual(root.childNames, [], attack)
        }
    }

    func testStyleValueCannotLeaveItsRule() throws {
        let attack = "serif;} * {display:none;}</style><script>x</script>"
        let markup: SVGMarkup = "<style>svg{font-family:\(style: attack);}</style>"
        let text = try markup.finished()
        XCTAssertEqual(text.filter { $0 == "{" }.count, 1)
        XCTAssertEqual(text.filter { $0 == "}" }.count, 1)
        XCTAssertEqual(try parse(text).childNames, [])
    }

    func testValidColoursAndNamesPassUnchanged() throws {
        for value in ["hsl(120deg 100% 50% / 0.5)", "rgba(248,250,252, 0.92)", "#ff00aa", "クラス", "流程"] {
            let attribute: SVGMarkup = "\(attribute: value)"
            let style: SVGMarkup = "\(style: value)"
            XCTAssertEqual(try attribute.finished(), value)
            XCTAssertEqual(try style.finished(), value)
        }
    }

    func testNonFiniteNumberFailsTheWholeMarkup() {
        for value in [Float.nan, .infinity, -.infinity] {
            var outer: SVGMarkup = "<g>"
            outer.append("<rect x=\"\(value, .two)\" y=\"\(value)\"/>")
            let wrapped: SVGMarkup = "\(outer)</g>"
            XCTAssertThrowsError(try wrapped.finished()) { error in
                guard case MermaidError.internalFailure = error else {
                    return XCTFail("unexpected error \(error)")
                }
            }
        }
    }

    /// The root element of `xml`, which must be well formed.
    private func parse(_ xml: String) throws -> XMLRoot {
        let root = XMLRoot()
        let parser = XMLParser(data: Data(xml.utf8))
        parser.delegate = root
        XCTAssertTrue(parser.parse(), "not well formed: \(xml)")
        return root
    }
}

/// Records the root element and the names of the elements inside it.
private final class XMLRoot: NSObject, XMLParserDelegate {
    private(set) var name: String?
    private(set) var attributes: [String: String] = [:]
    private(set) var childNames: [String] = []

    func parser(
        _ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
        qualifiedName: String?, attributes: [String: String]
    ) {
        if name == nil {
            name = elementName
            self.attributes = attributes
        } else {
            childNames.append(elementName)
        }
    }
}
