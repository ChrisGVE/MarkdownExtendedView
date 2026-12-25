// SwiftRenderBackendTests.swift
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

/// The messages and cases are those that the C interface of the Rust renderer gives.
final class SwiftRenderBackendTests: XCTestCase {

    private func render(
        _ code: String, format: MermaidDisplayFormat = .vectorSVG,
        options: MermaidRenderOptions = MermaidRenderOptions()
    ) -> MermaidRenderResult {
        SwiftRenderBackend().render(code: code, format: format, options: options)
    }

    private func svg(_ result: MermaidRenderResult, line: UInt = #line) throws -> String {
        guard case let .success(.svg(svg), _) = result else {
            XCTFail("expected a drawing, got \(result)", line: line)
            return ""
        }
        return svg
    }

    private func assertRenderError(
        _ result: MermaidRenderResult, _ message: String, line: UInt = #line
    ) {
        guard case let .renderError(actual) = result else {
            return XCTFail("expected .renderError, got \(result)", line: line)
        }
        XCTAssertEqual(actual, message, line: line)
    }

    // MARK: - Drawings

    func testDrawingHasItsSize() throws {
        let source = "stateDiagram-v2\n[*] --> Idle\nIdle --> [*]"
        let layout = try LayoutEngine.computeLayout(
            graph: MermaidParser.parse(source).graph, theme: .modern, config: LayoutConfig()
        )
        guard case let .success(.svg(svg), size) = render(source) else { return XCTFail("no drawing") }
        XCTAssertTrue(svg.hasPrefix("<svg"))
        XCTAssertEqual(size.width, CGFloat(layout.width), accuracy: 0.001)
        XCTAssertEqual(size.height, CGFloat(layout.height), accuracy: 0.001)
    }

    func testOptionsReachTheEngine() throws {
        let source = "flowchart TD\nA --> B\nA --> C"
        let options = MermaidRenderOptions(
            baseTheme: .mermaidDefault, colorOverrideMask: [.background, .accent],
            backgroundRGBA: 0x1122_33FF, accentRGBA: 0x4455_66FF, nodeSpacing: 70, rankSpacing: 80,
            preferredAspectWidth: 3, preferredAspectHeight: 1
        )
        let drawing = try svg(render(source, options: options))
        XCTAssertEqual(drawing, try MermaidEngine.renderSVG(source, config: options.config))
        XCTAssertTrue(drawing.contains("#112233") && drawing.contains("#445566"))
        XCTAssertNotEqual(drawing, try svg(render(source)))
    }

    // MARK: - Failures

    func testSizeOfTheSourceIsLimited() throws {
        let source = "flowchart LR\nA --> B"
        let length = UInt32(source.utf8.count)
        _ = try svg(render(source, options: MermaidRenderOptions(maxSourceBytes: length)))
        assertRenderError(
            render(source, options: MermaidRenderOptions(maxSourceBytes: length - 1)),
            "diagram source too large"
        )
        assertRenderError(render(String(repeating: "A", count: 262_145)), "diagram source too large")
    }

    func testNumberOfNodesIsLimited() throws {
        let source = "flowchart LR\nA --> B --> C"
        _ = try svg(render(source, options: MermaidRenderOptions(maxNodes: 3)))
        assertRenderError(render(source, options: MermaidRenderOptions(maxNodes: 2)), "diagram too large")
    }

    func testMistakesHaveTheirPlace() {
        guard case let .parseError(message, line, col) = render("flowchart LR\n  --> B") else {
            return XCTFail("expected .parseError")
        }
        XCTAssertEqual(message, "unexpected token '-->' at 2:3; expected node identifier")
        XCTAssertEqual(line, 2)
        XCTAssertEqual(col, 3)
        guard case .parseError(_, 2, nil) = render("flowchart LR\nsubgraph S\nA") else {
            return XCTFail("expected .parseError with a line alone")
        }
    }

    func testWhatIsNotDrawnIsUnsupported() {
        for (source, format, name) in [
            ("sankey-beta\nA,B,1", .vectorSVG, "sankey"), ("timeline\n2025 : A", .vectorSVG, "timeline"),
            ("", .vectorSVG, nil), ("flowchart LR\nA", .rasterPNG, nil),
        ] as [(String, MermaidDisplayFormat, String?)] {
            guard case let .unsupported(type) = render(source, format: format) else {
                XCTFail("expected .unsupported for \(source)")
                continue
            }
            XCTAssertEqual(type, name, source)
        }
    }

    func testEveryErrorBecomesAResult() {
        struct Unexpected: Error {}
        assertRenderError(
            SwiftRenderBackend.result { throw MermaidError.internalFailure(reason: "secret") },
            "internal error"
        )
        assertRenderError(SwiftRenderBackend.result { throw Unexpected() }, "internal error")
        assertRenderError(SwiftRenderBackend.result { throw CancellationError() }, "render cancelled")
    }

    func testCancelledRenderIsAnError() async {
        let result = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return self.render("flowchart LR\nA --> B")
        }.value
        assertRenderError(result, "render cancelled")
    }
}
