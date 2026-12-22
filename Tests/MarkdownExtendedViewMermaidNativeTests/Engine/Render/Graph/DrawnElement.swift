// DrawnElement.swift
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

@testable import MarkdownExtendedViewMermaidNative

/// A part of a document that can be seen, in a form that does not depend on how the
/// Rust or the Swift renderer writes it.
///
/// The two agree on every shape and number. These differences are removed here, because
/// the view that shows the diagrams cannot draw what the Rust renderer writes:
///
///   - arrowheads: `marker-start` and `marker-end` become the shapes of `SVGMarkers`,
///     whose own tests compare them with the recorded markers;
///   - text: each `<tspan>` becomes a line of its own, and fonts are left out;
///   - colours and their opacity take the form that `DisplayColor` gives them;
///   - links: `<a href>` becomes `<g data-href>`;
///   - label backgrounds that are fully transparent are left out.
enum DrawnElement: Equatable {
    /// The start or the end of any element but text, with its attributes.
    case shape(String)
    case text(PlacedText)

    static func == (lhs: DrawnElement, rhs: DrawnElement) -> Bool {
        switch (lhs, rhs) {
        case let (.shape(lhs), .shape(rhs)):
            return lhs == rhs
        case let (.text(lhs), .text(rhs)):
            // The Rust renderer rounds the shift of each line to two decimals, and the
            // size of the smallest labels as well.
            let sizes = [lhs, rhs].map { Double($0.size) ?? 0 }
            return abs(lhs.x - rhs.x) < 0.001 && abs(lhs.y - rhs.y) < 0.06 && abs(sizes[0] - sizes[1]) < 0.0051
                && [lhs.text, lhs.anchor, lhs.color, lhs.weight ?? ""]
                == [rhs.text, rhs.anchor, rhs.color, rhs.weight ?? ""]
        default:
            return false
        }
    }

    /// The visible elements of `svg`, a document made from `layout`.
    static func elements(of svg: String, layout: Layout) throws -> [DrawnElement] {
        let reader = DrawnElementReader(layout: layout)
        let parser = XMLParser(data: Data(svg.utf8))
        parser.delegate = reader
        XCTAssertTrue(parser.parse(), "not well formed: \(svg.prefix(200))")
        var elements = reader.elements
        for marker in reader.markers.reversed() {
            // The parser cannot read a second document before it is done with the first.
            let markup = try "<svg>\(reader.markup(of: marker).finished())</svg>"
            let drawn = try Self.elements(of: markup, layout: layout).dropFirst().dropLast()
            elements.insert(contentsOf: drawn, at: marker.position)
        }
        return elements.filter {
            guard case let .text(line) = $0 else { return true }
            return !line.text.allSatisfy(\.isWhitespace)
        }
    }
}

private final class DrawnElementReader: NSObject, XMLParserDelegate {
    /// A reference to a `<marker>` at one end of the path of an edge.
    struct Marker {
        /// Its place among the elements, after the path.
        var position: Int
        let reference: String
        let atStart: Bool
        /// The identifier of the edge.
        let edge: String
    }

    private(set) var elements: [DrawnElement] = []
    private(set) var markers: [Marker] = []

    private let layout: Layout
    /// The colours of the markers in `<defs>` by identifier.
    private var markerColors: [String: String] = [:]
    private var openMarker: String?
    private var isInDefinitions = false
    /// The weight of the `<text>` element that is open.
    private var inheritedWeight: String?
    /// The names of the open elements that are not drawn.
    private var skipped: [String] = []

    init(layout: Layout) { self.layout = layout }

    func parser(
        _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
        qualifiedName: String?, attributes: [String: String]
    ) {
        if name == "defs" { isInDefinitions = true }
        if name == "marker" { openMarker = attributes["id"] }
        if isInDefinitions {
            if name == "path", let openMarker { markerColors[openMarker] = attributes["stroke"] }
            return
        }
        switch name {
        case "text", "tspan": startText(name, attributes)
        case "rect" where attributes["fill-opacity"] == "0.00" && attributes["stroke-opacity"] == "0.00":
            skipped.append(name)
        default: startShape(name, attributes)
        }
    }

    private func startShape(_ name: String, _ attributes: [String: String]) {
        var attributes = Self.withPlainPaint(attributes)
        let references = ["marker-start", "marker-end"].map { attributes.removeValue(forKey: $0) }
        if let dashes = attributes["stroke-dasharray"] {
            attributes["stroke-dasharray"] = dashes.replacingOccurrences(of: ",", with: " ")
        }
        var name = name
        if name == "a" {
            name = "g"
            attributes["data-href"] = attributes.removeValue(forKey: "href")
            attributes["data-target"] = attributes.removeValue(forKey: "target")
            attributes["rel"] = nil
        }
        // Namespaces are not drawn, and the parser reports some of them.
        let list = attributes.filter { !$0.key.hasPrefix("x") || $0.key.count <= 2 }
            .sorted { $0.key < $1.key }
            .map { " \($0.key)=\"\($0.value)\"" }
        elements.append(.shape("<\(name)\(list.joined())>"))
        for (reference, atStart) in zip(references, [true, false]) {
            guard let reference, let edge = attributes["data-edge-id"] else { continue }
            // The end of the path comes first.
            markers.append(
                Marker(position: elements.count + 1, reference: reference, atStart: atStart, edge: edge)
            )
        }
    }

    /// The shape that stands for a marker. An edge without points has none.
    func markup(of marker: Marker) throws -> SVGMarkup {
        let id = String(marker.reference.dropFirst("url(#".count).dropLast())
        // The number of the colour follows the name.
        let name = id.split(separator: "-").dropLast().joined(separator: "-")
        let index = try XCTUnwrap(Int(marker.edge.dropFirst("edge-".count)))
        return SVGMarkers.marker(
            try XCTUnwrap(RecordedMarker.names[name], name), on: layout.edges[index].points,
            atStart: marker.atStart, color: try XCTUnwrap(markerColors[id], id)
        )
    }

    func parser(
        _ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?
    ) {
        if name == "defs" { isInDefinitions = false }
        if isInDefinitions || name == "defs" || name == "text" || name == "tspan" { return }
        if skipped.last == name {
            skipped.removeLast()
            return
        }
        elements.append(.shape("</\(name == "a" ? "g" : name)>"))
    }

    /// `attributes` with colours as `DisplayColor` writes them and one opacity for each.
    private static func withPlainPaint(_ attributes: [String: String]) -> [String: String] {
        var attributes = attributes
        for paint in ["fill", "stroke"] {
            guard let written = attributes[paint] else { continue }
            let color = DisplayColor(written)
            let opacity = color.opacity * (attributes["\(paint)-opacity"].flatMap(Float.init) ?? 1)
            attributes[paint] = color.code
            attributes["\(paint)-opacity"] = color == .none || opacity == 1 ? nil : String(format: "%.4f", opacity)
        }
        return attributes
    }

    // MARK: - Text

    private func startText(_ name: String, _ attributes: [String: String]) {
        func number(_ key: String) -> Double? { attributes[key].flatMap(Double.init) }
        if name == "text" {
            inheritedWeight = attributes["font-weight"]
            let paint = Self.withPlainPaint(attributes)
            elements.append(.text(PlacedText(
                x: number("x") ?? 0, y: number("y") ?? 0, anchor: attributes["text-anchor"] ?? "",
                size: attributes["font-size"] ?? "", color: "\(paint["fill"] ?? "") \(paint["fill-opacity"] ?? "")",
                weight: inheritedWeight
            )))
        } else if case var .text(line)? = elements.last {
            line.text = ""
            line.x = number("x") ?? line.x
            line.y += number("dy") ?? 0
            line.weight = attributes["font-weight"] ?? inheritedWeight
            elements.append(.text(line))
        }
    }

    func parser(_ parser: XMLParser, foundCharacters text: String) {
        guard !isInDefinitions, !elements.isEmpty else { return }
        switch elements[elements.count - 1] {
        case var .text(line):
            line.text += text
            elements[elements.count - 1] = .text(line)
        case let .shape(shape):
            elements[elements.count - 1] = .shape(shape + text)
        }
    }
}
