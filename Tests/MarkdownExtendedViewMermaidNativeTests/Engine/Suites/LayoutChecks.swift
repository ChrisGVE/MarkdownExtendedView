// LayoutChecks.swift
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

/// The checks that the test suites of the Rust renderer make of every layout and document,
/// with the same tolerances.
enum LayoutChecks {

    // MARK: Whole diagrams

    /// Makes every check of the Rust suites on `layout` and on the document drawn from it.
    ///
    /// - Parameter name: The kind and the name of the diagram, `flowchart/basic` for example.
    static func assertWellMade(
        _ layout: Layout, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        assertWellFormed(layout, name, file: file, line: line)
        try assertInvariants(layout, name, file: file, line: line)
        if name.hasPrefix("flowchart/") {
            assertFlowchartPartsAreApart(layout, name, file: file, line: line)
        }
        let svg = try GraphSVG.render(layout, theme: .modern, config: LayoutConfig())
        assertDocument(svg, name, file: file, line: line)
        for part in ["NaN", "inf"] {
            XCTAssertFalse(svg.contains(part), "\(name): contains \(part)", file: file, line: line)
        }
    }

    /// Makes the checks of the invariant suite: the rules of the renderer itself hold for
    /// `layout`, and the document drawn from it is complete.
    static func assertDrawable(
        _ layout: Layout, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        try assertInvariants(layout, name, file: file, line: line)
        let svg = try GraphSVG.render(layout, theme: .modern, config: LayoutConfig())
        assertDocument(svg, name, file: file, line: line)
    }

    private static func assertInvariants(
        _ layout: Layout, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let errors = try LayoutInvariants.validateLayoutInvariants(layout).map(\.description)
        XCTAssertEqual(errors, [], name, file: file, line: line)
    }

    /// The document is complete, and no number in its attributes is infinite or missing.
    static func assertDocument(
        _ svg: String, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        for part in ["<svg", "</svg>"] {
            XCTAssertTrue(svg.contains(part), "\(name): no \(part)", file: file, line: line)
        }
        XCTAssertNil(notFiniteAttribute(in: svg), name, file: file, line: line)
    }

    // MARK: Layouts

    /// Every number is finite, no size is negative and every node lies inside the picture.
    static func assertWellFormed(
        _ layout: Layout, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        func check(_ holds: Bool, _ part: String) {
            XCTAssertTrue(holds, "\(name): \(part)", file: file, line: line)
        }
        func checkFinite(_ numbers: [Float], _ part: String) {
            check(numbers.allSatisfy(\.isFinite), "\(part) is not finite: \(numbers)")
        }
        checkFinite([layout.width, layout.height], "layout")
        check(layout.width > 0 && layout.height > 0, "layout has no size")
        for (id, node) in layout.nodes {
            checkFinite([node.x, node.y, node.width, node.height], "node \(id)")
            checkFinite([node.label.width, node.label.height], "label of node \(id)")
            check(node.width >= 0 && node.height >= 0, "node \(id) has a negative size")
            check(isInside(rect(of: node), layout), "node \(id) is outside the layout")
        }
        for group in layout.subgraphs {
            checkFinite([group.x, group.y, group.width, group.height], "subgraph \(group.label)")
            check(group.width >= 0 && group.height >= 0, "subgraph \(group.label) has a negative size")
        }
        for edge in layout.edges {
            let anchors = [edge.labelAnchor, edge.startLabelAnchor, edge.endLabelAnchor]
            let points = edge.points + anchors.compactMap { $0 }
            checkFinite(points.flatMap { [$0.x, $0.y] }, "edge \(edge.from)->\(edge.to)")
        }
        if case let .graph(notes) = layout.diagram {
            for note in notes {
                checkFinite([note.x, note.y, note.width, note.height], "note at \(note.target)")
            }
        }
    }

    /// Subgraphs without a common node do not overlap, and no edge runs through its own label.
    static func assertFlowchartPartsAreApart(
        _ layout: Layout, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        for (index, left) in layout.subgraphs.enumerated() {
            let nodes = Set(left.nodes)
            for right in layout.subgraphs.dropFirst(index + 1) where nodes.isDisjoint(with: right.nodes) {
                XCTAssertFalse(
                    overlap(left, right), "\(name): subgraphs \(left.label) and \(right.label) overlap",
                    file: file, line: line
                )
            }
        }
        for edge in layout.edges {
            guard let label = labelRect(of: edge) else { continue }
            XCTAssertFalse(
                crosses(edge.points, label), "\(name): \(edge.from)->\(edge.to) runs through its label",
                file: file, line: line
            )
        }
    }

    /// No two labels cover more than one square unit of each other.
    static func assertLabelsAreApart(
        _ layout: Layout, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        let labels = layout.edges.compactMap { edge in
            labelRect(of: edge).map { (name: "\(edge.from)->\(edge.to)", rect: $0) }
        }
        for (index, label) in labels.enumerated() {
            for other in labels.dropFirst(index + 1) {
                XCTAssertLessThanOrEqual(
                    overlapArea(label.rect, other.rect), 1,
                    "\(name): the labels of \(label.name) and \(other.name)", file: file, line: line
                )
            }
        }
    }

    // MARK: Geometry

    static func rect(of node: NodeLayout) -> LayoutRect {
        LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height)
    }

    /// The place of the label in the middle of `edge`, when it has one.
    static func labelRect(of edge: EdgeLayout) -> LayoutRect? {
        guard let label = edge.label, let anchor = edge.labelAnchor else { return nil }
        return LayoutRect(
            x: anchor.x - label.width / 2, y: anchor.y - label.height / 2,
            width: label.width, height: label.height
        )
    }

    /// Whether `rect` lies inside the picture, to within a tenth of a unit.
    static func isInside(_ rect: LayoutRect, _ layout: Layout) -> Bool {
        rect.x >= -0.1 && rect.y >= -0.1
            && rect.x + rect.width <= layout.width + 0.1
            && rect.y + rect.height <= layout.height + 0.1
    }

    static func overlap(_ left: SubgraphLayout, _ right: SubgraphLayout) -> Bool {
        left.x < right.x + right.width && right.x < left.x + left.width
            && left.y < right.y + right.height && right.y < left.y + left.height
    }

    private static func overlapArea(_ a: LayoutRect, _ b: LayoutRect) -> Float {
        let width = min(a.x + a.width, b.x + b.width) - max(a.x, b.x)
        let height = min(a.y + a.height, b.y + b.height) - max(a.y, b.y)
        return width > 0 && height > 0 ? width * height : 0
    }

    static func crosses(_ path: [LayoutPoint], _ rect: LayoutRect) -> Bool {
        zip(path, path.dropFirst()).contains { segmentMeetsRect(from: $0, to: $1, rect) }
    }

    /// Cuts the segment off at each side of `rect`; something is left when the two meet.
    ///
    /// The suites have a function of their own for this, so that they do not rely on the one
    /// that the router uses.
    static func segmentMeetsRect(from a: LayoutPoint, to b: LayoutPoint, _ rect: LayoutRect) -> Bool {
        let (dx, dy) = (b.x - a.x, b.y - a.y)
        let sides: [(step: Float, room: Float)] = [
            (-dx, a.x - rect.x), (dx, rect.x + rect.width - a.x),
            (-dy, a.y - rect.y), (dy, rect.y + rect.height - a.y),
        ]
        var start: Float = 0
        var end: Float = 1
        for (step, room) in sides {
            if abs(step) <= Float.ulpOfOne {
                if room < 0 { return false }
                continue
            }
            let place = room / step
            if step < 0 {
                if place > end { return false }
                start = max(start, place)
            } else {
                if place < start { return false }
                end = min(end, place)
            }
        }
        return true
    }

    // MARK: Text

    /// The first attribute value with a word that stands for a number that is not finite.
    static func notFiniteAttribute(in svg: String) -> String? {
        let words: Set = ["nan", "inf", "+inf", "-inf", "infinity", "+infinity", "-infinity"]
        let parts = svg.utf8.split(separator: UInt8(ascii: "\""), omittingEmptySubsequences: false)
        for index in stride(from: 1, to: parts.count, by: 2) {
            let value = String(decoding: parts[index], as: UTF8.self).lowercased()
            // Every such word has an "n". Most values have none, and splitting them is slow.
            guard value.utf8.contains(UInt8(ascii: "n")) else { continue }
            let found = value.unicodeScalars.split { scalar in
                !(scalar.isASCII && scalar.properties.isAlphabetic)
                    && !("0"..."9").contains(scalar) && !"+-.".unicodeScalars.contains(scalar)
            }
            if found.contains(where: { words.contains(String($0)) }) { return value }
        }
        return nil
    }
}
