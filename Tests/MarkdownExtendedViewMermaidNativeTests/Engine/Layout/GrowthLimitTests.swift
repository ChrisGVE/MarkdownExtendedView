// GrowthLimitTests.swift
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

/// Short sources whose layout grows without a limit.
final class GrowthLimitTests: XCTestCase {

    private func render(_ source: String) throws {
        _ = try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern))
    }

    private func assertTooLarge(_ source: String, line: UInt = #line) {
        XCTAssertLessThan(source.utf8.count, 20_000, line: line)
        XCTAssertThrowsError(try render(source), line: line) {
            XCTAssertEqual($0 as? MermaidError, .tooLarge, line: line)
        }
    }

    /// Subgraphs in pairs that hold the pair before. Both of a pair move the same members, so
    /// each pair doubles the size of the drawing.
    private func doublingSubgraphs(_ pairs: Int) -> String {
        var source = "flowchart TD\nsubgraph a0\nx\nend\nsubgraph b0\ny\nend\n"
        for pair in 1...pairs {
            for name in ["a", "b"] {
                source += "subgraph \(name)\(pair)\na\(pair - 1)\nb\(pair - 1)\nend\n"
            }
        }
        return source + "subgraph T\np\na\(pairs)\nq\np --> r\nq --> r\nend\nT --> z\n"
    }

    func testRoutesOfDoublingSubgraphsAreLimited() throws {
        XCTAssertNoThrow(try render(doublingSubgraphs(6)))
        assertTooLarge(doublingSubgraphs(18))
    }

    /// States inside states of the same name double the drawing in the same way.
    func testRoutesOfStatesWithinThemselvesAreLimited() {
        assertTooLarge("""
            stateDiagram-v2
            state C3 {
            C0 --> s3
            state C0 {
            state C0 {
            state C0 {
            state C2 {
            C3 --> C4 : a long event label here
            note left of C0 : some note
            note left of C2 : some note
            C3 --> C2
            --
            C2
            note right of s0 : some note
            }
            state C2 {
            s2 --> s2 : a long event label here
            state C1 {
            s5 --> s1
            }
            C2 --> s3
            note right of C2 : some note
            s0 --> C0
            }
            state f2 <<fork>>
            s1 --> s3 : a long event label here
            }
            state C3 {
            state f1 <<fork>>
            }
            s0 --> C2 : a long event label here
            """)
    }

    /// A chain of `ranks` nodes, and edges from the top past the whole chain.
    private func edgesPastAChain(ranks: Int, sources: Int, targets: Int) -> String {
        func names(_ letter: String, _ count: Int, _ separator: String) -> String {
            (0..<count).map { "\(letter)\($0)" }.joined(separator: separator)
        }
        let ends = names("t", targets, " & ")
        return "flowchart TD\n\(names("n", ranks, " --> "))\nn\(ranks - 1) --> \(ends)\n"
            + "\(names("s", sources, " & ")) --> \(ends)"
    }

    func testEdgesOverManyRanksAreLimited() throws {
        XCTAssertNoThrow(try render(edgesPastAChain(ranks: 40, sources: 3, targets: 3)))
        assertTooLarge(edgesPastAChain(ranks: 1_200, sources: 20, targets: 20))
    }
}
