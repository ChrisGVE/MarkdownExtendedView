// DrawingCancellationTests.swift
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

/// One node can hold most of a diagram, so its rows and lines are not drawn to the end when
/// nobody waits for the picture any more.
final class DrawingCancellationTests: XCTestCase {
    private static func node(_ lines: [String]) -> NodeLayout {
        NodeLayout(
            id: "A", x: 0, y: 0, width: 200, height: 90_000,
            label: TextBlock(lines: lines, width: 100, height: 90_000), shape: .rectangle,
            style: NodeStyle(), hidden: false
        )
    }

    private static func layout(_ kind: DiagramKind, _ node: NodeLayout) -> Layout {
        var nodes = SortedMap<String, NodeLayout>()
        nodes[node.id] = node
        return Layout(
            kind: kind, nodes: nodes, edges: [], subgraphs: [], width: 200, height: 90_000,
            diagram: .graph(stateNotes: [])
        )
    }

    private static let entity = node(["Entity", "---"] + (0..<5_000).map { "string column\($0) PK" })
    private static let members = node(["Class", "---"] + (0..<5_000).map { "+member\($0)" })
    private static let text = node((0..<5_000).map { "line \($0)" })
    private static let dividers = node(Array(repeating: "---", count: 5_000))

    func testDrawingOfANodeStopsWhenCancelled() async {
        let nodes: [(DiagramKind, NodeLayout)] = [
            (.er, Self.entity), (.class, Self.members), (.flowchart, Self.text), (.class, Self.dividers),
        ]
        for (kind, node) in nodes {
            let share = await ProcessorTime.shareWhenCancelled {
                _ = GraphSVGWriter(kind: kind, theme: .modern, config: LayoutConfig()).node(node)
            }
            XCTAssertLessThan(share, 0.3, "\(kind) \(node.label.lines[0])")
        }
    }

    private struct IncompletePicture: Error {}

    /// A picture that lacks the rows not drawn any more must not be handed out.
    func testInterruptedDrawingIsNoPicture() async throws {
        let layout = Self.layout(.er, Self.entity)
        let whole = try GraphSVG.render(layout, theme: .modern, config: LayoutConfig())
        let started = expectation(description: "started")
        let task = Task.detached {
            started.fulfill()
            for _ in 0..<1_000 {
                let picture = try GraphSVG.render(layout, theme: .modern, config: LayoutConfig())
                if picture != whole { throw IncompletePicture() }
            }
        }
        await fulfillment(of: [started], timeout: 60)
        try await Task.sleep(nanoseconds: 20_000_000)
        task.cancel()
        let result = await task.result
        XCTAssertThrowsError(try result.get()) { XCTAssertTrue($0 is CancellationError, "\($0)") }
    }
}
