// PreferredAspectRatioTests.swift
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

/// The aspect ratio that a diagram or the options of a render ask for.
final class PreferredAspectRatioTests: XCTestCase {
    private let sources = [
        "flowchart LR\nsubgraph s\nA -->|label| B\nend\nB --> C", "classDiagram\nA <|-- B",
        "stateDiagram-v2\n[*] --> A", "erDiagram\nA ||--o{ B : has",
    ]

    private func svg(_ source: String, ratio: Float) throws -> String {
        var config = MermaidConfig(theme: .modern)
        config.layout.preferredAspectRatio = ratio
        return try MermaidEngine.renderSVG(source, config: config)
    }

    func testAnyPositiveRatioDraws() throws {
        for source in sources {
            let ratios: [Float] = [
                .leastNonzeroMagnitude, 1e-38, 1e-6, 1e-3, 1, 1e3, 1e6, 1e38, .greatestFiniteMagnitude,
            ]
            for ratio in ratios {
                let document = try XCTUnwrap(SVGDisplayDocument(svg: svg(source, ratio: ratio)), "\(ratio)")
                XCTAssertGreaterThan(try XCTUnwrap(document.aspectRatio), 0, "\(ratio)")
            }
        }
    }

    func testRatioFromTheSourceDraws() throws {
        for ratio in ["1e38", "1e-38", "\"1e19:1e-19\"", "{\"width\": 1e-19, \"height\": 1e19}"] {
            let source = "%%{init: {\"preferredAspectRatio\": \(ratio)}}%%\nflowchart LR\nA --> B"
            XCTAssertNoThrow(try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern)), ratio)
        }
    }

    func testRatiosOutsideTheRangeDrawLikeTheNearestOne() throws {
        XCTAssertEqual(try svg(sources[0], ratio: 1e38), try svg(sources[0], ratio: 1e6))
        XCTAssertEqual(try svg(sources[0], ratio: 1e-38), try svg(sources[0], ratio: 1e-6))
        XCTAssertNotEqual(try svg(sources[0], ratio: 1e5), try svg(sources[0], ratio: 1e6))
    }

    /// Two numbers can have a quotient that is too small or too large for a number.
    func testRatioWithoutASizeIsIgnored() throws {
        let plain = try MermaidEngine.renderSVG(sources[0], config: MermaidConfig(theme: .modern))
        XCTAssertEqual(try svg(sources[0], ratio: 0), plain)
        XCTAssertEqual(try svg(sources[0], ratio: .infinity), plain)
    }
}
