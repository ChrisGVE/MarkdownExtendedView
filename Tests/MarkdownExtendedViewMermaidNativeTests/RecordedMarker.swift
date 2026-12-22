// RecordedMarker.swift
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

import CoreGraphics
import XCTest
@testable import MarkdownExtendedViewMermaidNative

/// A `<marker>` element recorded from the Rust renderer, drawn by Core Graphics.
struct RecordedMarker {
    static let names: [String: SVGMarkerShape] = [
        "arrow": .arrowEnd, "arrow-start": .arrowStart, "arrow-seq": .messageEnd,
        "arrow-start-seq": .messageStart, "arrow-state": .transition,
        "arrow-class-open": .openTriangleEnd, "arrow-class-open-start": .openTriangleStart,
        "arrow-class-dep": .dependencyEnd, "arrow-class-dep-start": .dependencyStart,
    ]
    /// The colour of the first set of markers in each recorded document.
    static let color = ReferenceDrawing.color(0x64748b)

    let id: String
    /// The whole element, inside `<defs>`.
    let markup: String
    private let viewBox: CGRect
    private let size: CGSize
    private let reference: CGPoint
    private let path: CGPath
    private let isFilled: Bool
    private let turnsAtStart: Bool

    /// The recorded markers by name, without the number of their colour.
    static func all() throws -> [String: RecordedMarker] {
        var markers: [String: RecordedMarker] = [:]
        for shell in ["sequence", "state", "class"] {
            let svg = try XCTUnwrap(RenderGoldens.helpers()["shell \(shell)"])
            for element in matches(of: "<marker .*?</marker>", in: svg) {
                let id = try attribute("id", of: element)
                guard id.hasSuffix("-0") else { continue }
                markers[String(id.dropLast(2))] = try RecordedMarker(element)
            }
        }
        return markers
    }

    private init(_ element: String) throws {
        func number(_ name: String) throws -> CGFloat {
            CGFloat(try XCTUnwrap(Double(Self.attribute(name, of: element))))
        }
        id = try Self.attribute("id", of: element)
        markup = "<defs>\(element)</defs>"
        let box = try Self.attribute("viewBox", of: element).split(separator: " ").compactMap { Double($0) }
        viewBox = CGRect(x: box[0], y: box[1], width: box[2], height: box[3])
        size = CGSize(width: try number("markerWidth"), height: try number("markerHeight"))
        reference = CGPoint(x: try number("refX"), y: try number("refY"))
        path = try Self.path(Self.attribute("d", of: element))
        isFilled = try Self.attribute("fill", of: element) != "none"
        turnsAtStart = try Self.attribute("orient", of: element) == "auto-start-reverse"
        XCTAssertEqual(try Self.attribute("markerUnits", of: element), "userSpaceOnUse")
        XCTAssertEqual(try Self.attribute("stroke-width", of: element), "1")
    }

    /// Draw the marker at an end of the line through `points`.
    func draw(on drawing: ReferenceDrawing, at points: [CGPoint], atStart: Bool) {
        var points = points
        while points.count > 2, points[points.count - 1] == points[points.count - 2] { points.removeLast() }
        let (from, to) = atStart ? (points[0], points[1]) : (points[points.count - 2], points[points.count - 1])
        let end = atStart ? from : to
        let scale = min(size.width / viewBox.width, size.height / viewBox.height)

        let context = drawing.context
        context.saveGState()
        context.translateBy(x: end.x, y: end.y)
        context.rotate(by: atan2(to.y - from.y, to.x - from.x) + (atStart && turnsAtStart ? .pi : 0))
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -reference.x, y: -reference.y)
        // The frame of the marker, with the view box in its middle, cuts off the rest.
        context.clip(to: viewBox.insetBy(
            dx: (viewBox.width - size.width / scale) / 2, dy: (viewBox.height - size.height / scale) / 2
        ))
        context.setFillColor(Self.color)
        context.setStrokeColor(Self.color)
        context.setLineWidth(1)
        context.setMiterLimit(4)
        context.addPath(path)
        context.drawPath(using: isFilled ? .fillStroke : .stroke)
        context.restoreGState()
    }

    // MARK: - Reading

    /// Read a path of the absolute commands M, L, V and Z.
    private static func path(_ data: String) throws -> CGPath {
        let path = CGMutablePath()
        var words = data.split(separator: " ")[...]
        func number() throws -> Double { try XCTUnwrap(Double(words.popFirst() ?? "")) }
        while let command = words.popFirst() {
            switch command.uppercased() {
            case "M": path.move(to: CGPoint(x: try number(), y: try number()))
            case "L": path.addLine(to: CGPoint(x: try number(), y: try number()))
            case "V": path.addLine(to: CGPoint(x: path.currentPoint.x, y: try number()))
            case "Z": path.closeSubpath()
            default: XCTFail("unknown path command \(command)")
            }
        }
        return path
    }

    private static func attribute(_ name: String, of element: String) throws -> String {
        let match = try XCTUnwrap(matches(of: " \(name)=\"[^\"]*\"", in: element).first, name)
        return String(match.dropFirst(name.count + 3).dropLast())
    }

    private static func matches(of pattern: String, in text: String) -> [String] {
        var found: [String] = []
        var rest = text.startIndex..<text.endIndex
        while let range = text.range(of: pattern, options: .regularExpression, range: rest) {
            found.append(String(text[range]))
            rest = range.upperBound..<text.endIndex
        }
        return found
    }
}
