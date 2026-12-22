// SubgraphPassComparison.swift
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

/// Runs a pass on recorded nodes and compares every position and size.
extension XCTestCase {
    /// Run `body` on the nodes of every case, and compare with the results of `pass`.
    ///
    /// - Parameter changing: the least number of cases in which the pass changes a node.
    func compareSubgraphPass(
        _ pass: String, changing: Int, line: UInt = #line,
        _ body: (SubgraphFixtures.Case, Graph, inout SortedMap<String, NodeLayout>) throws -> Void
    ) throws {
        var changed = 0
        for entry in try SubgraphFixtures.cases() {
            var nodes = entry.nodes
            try body(entry, entry.graph.graph(), &nodes)
            let results = entry.results(of: pass)
            if !results.contains(nodes) {
                XCTFail("\(entry.name): \(difference(nodes, results))", line: line)
            }
            if entry.passes[pass] != nil { changed += 1 }
        }
        XCTAssertGreaterThanOrEqual(changed, changing, line: line)
    }

    private func difference(
        _ nodes: SortedMap<String, NodeLayout>, _ results: [SortedMap<String, NodeLayout>]
    ) -> String {
        zip(nodes.values, results.first?.values ?? []).filter { $0 != $1 }
            .map {
                "\($0.id) \(($0.x, $0.y, $0.width, $0.height)) not "
                    + "\(($1.x, $1.y, $1.width, $1.height))"
            }
            .joined(separator: ", ")
    }
}
