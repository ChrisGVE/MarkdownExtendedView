// SequenceSVGHostileTests.swift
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
final class SequenceSVGHostileTests: XCTestCase {
    private static let payloads = [
        "\"><script>alert(1)</script>", "x\" onload=\"alert(1)", "' onclick='a", "]]>&#x0;&amp;<!--",
        "<!DOCTYPE><!ENTITY>", "url(https://e.example/a#b)", "rgb(1,2", "rgb", "</text></svg>",
        "a\u{0}\u{1}b\\`{}@import",
    ]

    // MARK: - The colour of a box

    /// The author writes this colour in any form, and the parser hands it on unchanged.
    private func fill(ofBoxIn color: String?) throws -> String {
        let box = SequenceBoxLayout(x: 1, y: 2, width: 3, height: 4, label: nil, color: color)
        let markup = try SequenceSVGWriter(theme: .modern, config: LayoutConfig()).box(box).finished()
        let start = "<rect x=\"1.00\" y=\"2.00\" width=\"3.00\" height=\"4.00\" "
        let end = " stroke=\"#94A3B8\" stroke-width=\"1.2\"/>"
        XCTAssertTrue(markup.hasPrefix(start) && markup.hasSuffix(end), markup)
        return String(markup.dropFirst(start.count).dropLast(end.count))
    }

    func testColoursTintABox() throws {
        let fills = [
            ("Aqua", "fill=\"Aqua\" fill-opacity=\"0.12\""), ("#abc", "fill=\"#abc\" fill-opacity=\"0.12\""),
            ("rgb(1, 2, 3)", "fill=\"#010203\" fill-opacity=\"0.12\""),
            ("rgba(1,2,3,0.5)", "fill=\"#010203\" fill-opacity=\"0.06\""),
            ("transparent", "fill=\"none\""), ("none", "fill=\"none\""),
        ]
        for (color, fill) in fills {
            XCTAssertEqual(try self.fill(ofBoxIn: color), fill)
        }
        XCTAssertEqual(try fill(ofBoxIn: nil), "fill=\"none\"")
    }

    func testWhatIsNoColourBecomesGrey() throws {
        let others = [
            "", " ", "\"", "'", "red\"", "red;fill:url(#a)", "url(#a)", "URL(javascript:alert(1))", "rgb(", "rgb()",
            "rgb(1,2,3", "rgb(1,,3)", "rgba(1,2,3,)", "rgb(nan,inf,1e99)", "hsl(1", "hsl(1,2%", "#", "#12", "#ggg",
            "#12345\u{301}", "expression(alert(1))", "var(--x)", "red\u{0}", "currentColor\"/><a/>",
        ]
        for color in Self.payloads + others {
            XCTAssertEqual(try fill(ofBoxIn: color), "fill=\"#808080\" fill-opacity=\"0.12\"", color)
        }
    }

    // MARK: - Whole documents

    /// `layout` with `payload` for each text its author can write.
    private func hostile(_ layout: Layout, _ payload: String) throws -> Layout {
        var layout = layout
        let label = "\(payload) \(payload)"
        func replaced(_ block: TextBlock) -> TextBlock {
            TextBlock(lines: block.lines.map { _ in label }, width: block.width, height: block.height)
        }
        func replaced(_ node: NodeLayout) -> NodeLayout {
            var node = node
            node.label = replaced(node.label)
            node.style.textColor = payload
            node.link = NodeLink(url: payload, title: payload, target: payload)
            return node
        }
        layout.nodes.updateValues { _, node in node = replaced(node) }
        for index in layout.edges.indices {
            layout.edges[index].label = layout.edges[index].label.map(replaced)
            layout.edges[index].startLabel = layout.edges[index].startLabel.map(replaced)
            layout.edges[index].endLabel = layout.edges[index].endLabel.map(replaced)
            layout.edges[index].overrideStyle = EdgeStyleOverride(
                stroke: payload, dasharray: payload, labelColor: payload
            )
        }
        guard case var .sequence(data) = layout.diagram else { throw MermaidError.unsupported(layout.kind) }
        data.footboxes = data.footboxes.map(replaced)
        for index in data.boxes.indices {
            data.boxes[index].color = payload
            data.boxes[index].label = data.boxes[index].label.map(replaced)
        }
        for index in data.frames.indices {
            data.frames[index].label.text = replaced(data.frames[index].label.text)
            for section in data.frames[index].sectionLabels.indices {
                data.frames[index].sectionLabels[section].text = TextBlock(lines: [label], width: 9, height: 9)
            }
        }
        for index in data.notes.indices { data.notes[index].label = replaced(data.notes[index].label) }
        layout.diagram = .sequence(data)
        return layout
    }

    func testTextsOfTheAuthorStayInTheirPlace() throws {
        let recording = try XCTUnwrap(SequenceSVGRecording.all(.everything).first)
        let known = try Contents(of: recording.render())
        for payload in Self.payloads {
            let layout = try hostile(recording.layout, payload)
            let svg = try SequenceSVG.render(layout, theme: recording.theme, config: LayoutConfig())
            XCTAssertTrue(SVGSanitizer.sanitize(svg) == svg, payload)

            let contents = try Contents(of: svg)
            XCTAssertEqual(contents.names.subtracting(known.names), [], payload)
            let shown = XMLCharacters.removingForbidden(from: payload)
            XCTAssertTrue(contents.texts.contains("\(shown) \(shown)"), payload)
            XCTAssertEqual(contents.links, [shown], payload)
        }
    }

    /// The view must survive them as well.
    func testTheyCanBeDrawn() async throws {
        let recording = try XCTUnwrap(SequenceSVGRecording.all(.fixtures).first { $0.name == "frames" })
        for payload in ["\"><script>alert(1)</script>", "rgb(1,2"] {
            var layout = try hostile(recording.layout, payload)
            guard case var .sequence(data) = layout.diagram else { return XCTFail("no sequence") }
            data.boxes = [SequenceBoxLayout(x: 0, y: 0, width: 90, height: 90, label: nil, color: payload)]
            layout.diagram = .sequence(data)
            let svg = try SequenceSVG.render(layout, theme: recording.theme, config: LayoutConfig())
            _ = try await SVGRasterizer.png(of: .init(svg: svg, width: 200, height: 270))
        }
    }

    /// What a reader finds in a document.
    private struct Contents {
        /// The names of elements, and of attributes with that of their element.
        let names: Set<String>
        let texts: Set<String>
        let links: Set<String>

        init(of svg: String) throws {
            let reader = Reader()
            let parser = XMLParser(data: Data(svg.utf8))
            parser.delegate = reader
            XCTAssertTrue(parser.parse(), "not well formed")
            (names, texts, links) = (reader.names, Set(reader.texts), reader.links)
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
