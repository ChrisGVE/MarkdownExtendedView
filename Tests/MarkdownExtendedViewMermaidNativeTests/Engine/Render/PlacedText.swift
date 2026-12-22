// PlacedText.swift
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

import Foundation
import XCTest

/// A line of text as a viewer places it, read from SVG markup.
///
/// The Rust renderer writes the lines of a label as `<tspan>` elements inside one
/// `<text>`, each shifted from the one before. The Swift renderer writes one `<text>`
/// for each line. Both read the same here, so their placement can be compared.
struct PlacedText {
    var text = ""
    var x: Double
    var y: Double
    let anchor: String
    let size: String
    let color: String
    var weight: String?

    /// The visible lines in `markup`, in the order in which they are written.
    static func lines(in markup: String) throws -> [PlacedText] {
        let reader = Reader()
        let parser = XMLParser(data: Data("<svg>\(markup)</svg>".utf8))
        parser.delegate = reader
        XCTAssertTrue(parser.parse(), "not well formed: \(markup)")
        return reader.lines.filter { !$0.text.allSatisfy(\.isWhitespace) }
    }

    private final class Reader: NSObject, XMLParserDelegate {
        var lines: [PlacedText] = []
        /// The weight of the `<text>` element that is open.
        private var inheritedWeight: String?

        func parser(
            _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
            qualifiedName: String?, attributes: [String: String]
        ) {
            func number(_ key: String) -> Double? { attributes[key].flatMap(Double.init) }
            if name == "text" {
                inheritedWeight = attributes["font-weight"]
                lines.append(PlacedText(
                    x: number("x") ?? 0, y: number("y") ?? 0, anchor: attributes["text-anchor"] ?? "",
                    size: attributes["font-size"] ?? "", color: attributes["fill"] ?? "",
                    weight: attributes["font-weight"]
                ))
            } else if name == "tspan", var line = lines.last {
                line.text = ""
                line.x = number("x") ?? line.x
                line.y += number("dy") ?? 0
                line.weight = attributes["font-weight"] ?? inheritedWeight
                lines.append(line)
            }
        }

        func parser(_ parser: XMLParser, foundCharacters text: String) {
            guard !lines.isEmpty else { return }
            lines[lines.count - 1].text += text
        }
    }
}
