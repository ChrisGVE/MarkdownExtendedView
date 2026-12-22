// GraphSVGHostileTests.swift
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

/// Texts that try to leave the place they are written to.
final class GraphSVGHostileTests: XCTestCase {
    /// Free of blanks, so that an entity reads each as one word.
    private static let payloads = [
        "\"><script>alert(1)</script>", "x\"/onload=\"alert(1)", "'onclick='a", "]]>&#x0;&amp;<!--",
        "<!DOCTYPE><!ENTITY>", "url(https://e.example/a#b)", "rgb", "</text></svg>", "a\u{0}\u{1}b\\`{}@import",
    ]

    /// Every layout with hand-placed nodes, with `payload` for each text its author can
    /// write.
    private func hostile(_ recording: GraphRecording, _ payload: String) -> Layout {
        var layout = recording.layout
        let label = "\(payload) \(payload)"
        func replace(_ block: inout TextBlock) {
            block.lines = block.lines.map {
                $0.allSatisfy(\.isWhitespace) || SVGTextWriter.isDivider($0) ? $0 : label
            }
        }
        func replace(_ style: inout NodeStyle) {
            style = NodeStyle(
                fill: payload, stroke: payload, textColor: payload, strokeWidth: 1,
                strokeDasharray: payload, lineColor: payload
            )
        }
        layout.nodes.updateValues { _, node in
            replace(&node.label)
            replace(&node.style)
            node.link = NodeLink(url: payload, title: payload, target: payload)
            node.icon = "icon \(payload)"
        }
        for index in layout.subgraphs.indices {
            replace(&layout.subgraphs[index].labelBlock)
            replace(&layout.subgraphs[index].style)
            layout.subgraphs[index].icon = "icon \(payload)"
        }
        for index in layout.edges.indices {
            if var block = layout.edges[index].label {
                replace(&block)
                layout.edges[index].label = block
            }
            layout.edges[index].overrideStyle = EdgeStyleOverride(
                stroke: payload, dasharray: payload, labelColor: payload
            )
        }
        return layout
    }

    func testTextsOfTheAuthorStayInTheirPlace() throws {
        let recordings = try GraphRecording.all().filter { $0.name.hasPrefix("everything-") }
        XCTAssertEqual(recordings.count, 4)
        for recording in recordings {
            let harmless = try GraphSVG.render(recording.layout, theme: recording.theme, config: LayoutConfig())
            let known = try Contents(of: harmless).names
            for payload in Self.payloads {
                let name = "\(recording.name) \(payload)"
                let layout = hostile(recording, payload)
                let svg = try GraphSVG.render(layout, theme: recording.theme, config: LayoutConfig())
                XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, name)

                let contents = try Contents(of: svg)
                XCTAssertEqual(contents.names.subtracting(known), [], name)
                let shown = XMLCharacters.removingForbidden(from: payload)
                XCTAssertTrue(contents.texts.contains { $0.contains(shown) }, name)
                XCTAssertEqual(contents.links, [shown], name)
                XCTAssertFalse(svg.contains("icon "), name)
            }
        }
    }

    /// The view must survive them as well.
    func testTheyCanBeDrawn() async throws {
        let recording = try XCTUnwrap(GraphRecording.all().first { $0.name == "everything-class" })
        for payload in Self.payloads.prefix(2) {
            let layout = hostile(recording, payload)
            let svg = try GraphSVG.render(layout, theme: recording.theme, config: LayoutConfig())
            _ = try await SVGRasterizer.png(of: .init(svg: svg, width: 200, height: 270))
        }
    }

    /// What a reader finds in a document.
    private struct Contents {
        /// The names of elements, and of attributes with that of their element.
        var names: Set<String>
        var texts: [String]
        var links: Set<String>

        init(of svg: String) throws {
            let reader = Reader()
            let parser = XMLParser(data: Data(svg.utf8))
            parser.delegate = reader
            XCTAssertTrue(parser.parse(), "not well formed")
            (names, texts, links) = (reader.names, reader.texts, reader.links)
        }

        private final class Reader: NSObject, XMLParserDelegate {
            var names: Set<String> = []
            var texts: [String] = []
            var links: Set<String> = []

            func parser(
                _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String]
            ) {
                names.insert(name)
                names.formUnion(attributes.keys.map { "\(name) \($0)" })
                texts.append("")
                if let link = attributes["data-href"] { links.insert(link) }
            }

            func parser(_ parser: XMLParser, foundCharacters text: String) {
                texts[texts.count - 1] += text
            }
        }
    }
}
