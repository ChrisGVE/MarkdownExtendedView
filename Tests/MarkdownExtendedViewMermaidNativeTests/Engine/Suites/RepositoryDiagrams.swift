// RepositoryDiagrams.swift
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

/// More Mermaid sources from the repository of the Rust renderer (commit 25e03e8).
///
/// `Fixtures/Repository` holds the flowchart, class, state and entity-relationship diagrams
/// of its folders `benches/fixtures` and `docs/comparison_sources`, under the same names.
/// Ten more in `docs/comparison_sources` have the same text as a file in `Fixtures/Mermaid`,
/// where they are named by kind.
enum RepositoryDiagrams {
    private static let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures")

    /// The names of all sources in `Fixtures/Repository`, sorted.
    static func names() throws -> [String] {
        let root = folder.appendingPathComponent("Repository")
        return try FileManager.default.subpathsOfDirectory(atPath: root.path)
            .filter { $0.hasSuffix(".mmd") }.map { String($0.dropLast(4)) }.sorted()
    }

    static func source(_ name: String) throws -> String {
        try String(
            contentsOf: folder.appendingPathComponent("Repository/\(name).mmd"), encoding: .utf8
        )
    }

    /// The layout of a source in `Fixtures/Repository`.
    static func layout(_ name: String) throws -> Layout {
        try layout(of: source(name))
    }

    /// The layout of a source in `Fixtures/Mermaid`.
    static func fixtureLayout(_ name: String) throws -> Layout {
        try layout(of: XCTUnwrap(ParserFixtures.sources()[name], name))
    }

    /// The layout of `source` as the Rust suites make it: with the modern theme and the
    /// standard settings, without those that the source itself asks for.
    ///
    /// The suites do not look for mistakes in the source first. The check would refuse four
    /// of the sources, because it takes a line that starts with `<<interface>>` or with a node
    /// named `END` for a mistake.
    static func layout(of source: String) throws -> Layout {
        try LayoutEngine.computeLayout(
            graph: MermaidParser.parseUnchecked(ScalarText(source)).graph, theme: .modern,
            config: LayoutConfig()
        )
    }
}

extension Layout {
    func node(_ id: String, line: UInt = #line) throws -> NodeLayout {
        try XCTUnwrap(nodes[id], "no node \(id)", line: line)
    }

    func edge(_ from: String, _ to: String, line: UInt = #line) throws -> EdgeLayout {
        try XCTUnwrap(
            edges.first { $0.from == from && $0.to == to }, "no edge \(from)->\(to)", line: line
        )
    }
}
