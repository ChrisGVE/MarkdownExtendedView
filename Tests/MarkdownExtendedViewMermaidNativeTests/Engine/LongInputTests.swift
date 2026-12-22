// LongInputTests.swift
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

/// Input that once took quadratic time. Each kind is worked on at two lengths, one
/// four times the other: linear time grows by 4 and quadratic time by 16.
final class LongInputTests: XCTestCase {
    private let long = MermaidRenderGuard.maxSourceBytes / 4

    /// The processor time, in seconds, that this thread spends on `work`.
    private func processorTime(of work: () -> Void) -> Double {
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        work()
        return Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1e9
    }

    private func assertLinear(_ name: String, line: UInt = #line, _ work: (Int) -> Void) {
        // A disturbed measurement gets two more chances; quadratic time fails all.
        let isLinear = (0..<3).contains { _ in
            let times = [long / 4, long].map { length in processorTime { work(length) } }
            return times[1] < times[0] * 8 + 0.005
        }
        XCTAssertTrue(isLinear, name, line: line)
    }

    // MARK: - Subgraphs

    func testRepeatedNodeInNestedSubgraphs() {
        assertLinear("nested subgraphs") { length in
            let depth = length / 33
            let source = "flowchart LR\n" + String(repeating: "subgraph a\n", count: depth)
                + String(repeating: "A;", count: length / 4) + "\n" + String(repeating: "end\n", count: depth)
            _ = try? MermaidParser.parse(source)
        }
    }

    func testNodesOfAnInnerSubgraphAreInTheOuterOneOnce() throws {
        let source = "flowchart LR\nsubgraph a\nA\nsubgraph b\nB;A;B\nend\nA;B;C\nend\n"
        let graph = try MermaidParser.parse(source).graph
        XCTAssertEqual(graph.subgraphs.map(\.nodes), [["A", "B", "C"], ["B", "A"]])
    }

    // MARK: - Labels

    func testTabs() {
        func width(_ text: String) -> Float? {
            TextMeasurer.shared.width(of: text, fontSize: 16, fontFamily: "")
        }
        assertLinear("tabs") { length in _ = width(String(repeating: "\t", count: length)) }
        XCTAssertEqual(width("é\t\u{301}b"), width("é    \u{301}b"))
    }

    /// The text of the innermost group passes through every level around it.
    func testTextInDeeplyNestedMathIsKept() {
        let depth = PlainMathRenderer.maxDepth - 1
        let text = String(repeating: "a ", count: 500) + "b"
        let math = String(repeating: "x^{", count: depth) + text + String(repeating: "}", count: depth)
        let rendered = PlainMathRenderer.render(ScalarText(math)).string
        XCTAssertTrue(rendered.hasPrefix("x^(x"), String(rendered.prefix(20)))
        XCTAssertTrue(rendered.contains(text))
    }
}
