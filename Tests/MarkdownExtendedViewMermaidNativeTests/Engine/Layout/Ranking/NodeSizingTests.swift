// NodeSizingTests.swift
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

final class NodeSizingTests: XCTestCase {

    private struct SizeCase: Decodable {
        var name: String
        var shape: String
        var kind: String
        var lines: [String]
        var label: RankingFixtures.Size
        var padding: RankingFixtures.Point
        var fontSize: Float
        var size: RankingFixtures.Size
    }

    func testSizesMatchTheRustRenderer() throws {
        let cases = try RankingFixtures.cases(SizeCase.self, "node-sizes")
        XCTAssertGreaterThan(cases.count, 300)
        XCTAssertEqual(Set(cases.map(\.shape)).count, RankingFixtures.shapes.count)
        for entry in cases {
            var config = LayoutConfig()
            config.nodePaddingX = entry.padding.x
            config.nodePaddingY = entry.padding.y
            var theme = Theme.modern
            theme.fontSize = entry.fontSize
            let size = NodeSizing.shapeSize(
                try RankingFixtures.value(entry.shape, of: RankingFixtures.shapes),
                label: TextBlock(
                    lines: entry.lines, width: entry.label.width, height: entry.label.height
                ),
                config: config, theme: theme,
                kind: try RankingFixtures.value(entry.kind, of: DiagramKind.allCases)
            )
            XCTAssertEqual(
                RankingFixtures.Size(width: size.width, height: size.height), entry.size,
                "\(entry.name) \(entry.shape) \(entry.kind)"
            )
        }
    }

    func testDividerLineIsThreeDashesAlone() {
        XCTAssertTrue(NodeSizing.hasDividerLine(label(["Name", "\u{3000}---\t"])))
        XCTAssertFalse(NodeSizing.hasDividerLine(label(["----", "- --"])))
    }

    func testEmptyLabelIsOneLineWithoutText() {
        XCTAssertTrue(NodeSizing.isEmpty(label([" \t"])))
        XCTAssertFalse(NodeSizing.isEmpty(label([])))
        XCTAssertFalse(NodeSizing.isEmpty(label(["", ""])))
    }

    private func label(_ lines: [String]) -> TextBlock {
        TextBlock(lines: lines, width: 0, height: 0)
    }
}
