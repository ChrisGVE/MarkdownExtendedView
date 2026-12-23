// SubgraphCleanupTests.swift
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

/// The layout of a diagram runs the spacing passes without the check that a debug build
/// has for their result.
final class SubgraphCleanupTests: XCTestCase {

    /// The spacing passes cannot separate these subgraphs. They must not stop the
    /// layout, in a debug build either.
    func testOverlappingSubgraphsAreAccepted() throws {
        let broken = try SubgraphFixtures.cases().filter { $0.violationAfterCleanup != nil }
        XCTAssertFalse(broken.isEmpty)
        for entry in broken {
            var nodes = entry.nodes
            XCTAssertNoThrow(
                try SubgraphSpacing.applyCleanupPasses(
                    entry.graph.graph(), nodes: &nodes, theme: entry.theme, config: entry.config
                ),
                entry.name
            )
            XCTAssertEqual([nodes], entry.results(of: "cleanup"), entry.name)
        }
    }
}
