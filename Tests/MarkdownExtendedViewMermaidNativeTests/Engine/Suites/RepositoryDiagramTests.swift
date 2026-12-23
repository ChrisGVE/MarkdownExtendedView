// RepositoryDiagramTests.swift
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

/// The invariant suite of the Rust renderer, for the kinds that are laid out as graphs: every
/// diagram in its repository has a layout that keeps the rules, and can be drawn.
///
/// `FixtureLayoutTests` and the classes beside it do this for the sources in `Fixtures/Mermaid`.
/// Here are the others. Large flowcharts need seconds in a debug build, so they are in small
/// groups. Each group has a class of its own, and the classes can run at the same time.
private enum RepositoryGroups {
    static let loops = [
        "benches/flowchart_selfloop_bidi", "benches/flowchart_fanout_returns",
        "benches/flowchart_flow_direction_backtrack", "benches/flowchart_backedges_subgraphs",
    ]
    static let feedback = ["benches/flowchart_mega_braid_feedback", "benches/flowchart_grid_feedback"]
    static let hubs = ["benches/flowchart_mega_multihub_control", "benches/flowchart_mega_event_mesh"]
    static let crossings = [
        "benches/flowchart_weave", "benches/flowchart_lanes_crossfeed",
        "benches/expanded/flowchart_starburst",
    ]
    static let parallelEdges = [
        "benches/flowchart_parallel_edges_bundle", "benches/flowchart_parallel_label_stack",
        "benches/flowchart_parallel_merges",
    ]
    static let ports = [
        "benches/flowchart_ports_heavy", "benches/flowchart_port_alignment_matrix",
        "benches/flowchart_path_occlusion_maze",
    ]
    static let subgraphs = [
        "benches/flowchart_subgraph_boundary_intrusion", "benches/flowchart_direction_conflict",
        "benches/flowchart_nested_clusters", "comparison_sources/flowchart_cross_subgraph_labels",
    ]
    static let regions = [
        "benches/flowchart_mega_nested_regions", "benches/flowchart_mega_crosslane_subgraphs",
    ]
    static let large = ["benches/flowchart_large"]

    /// `LayoutSuiteTests` and `GraphRouteTests` look closer at these and check them as well.
    static let elsewhere = [
        "benches/flowchart_label_collision", "benches/flowchart_long_edge_labels",
        "comparison_sources/flowchart_cycles", "comparison_sources/flowchart_dense",
        "comparison_sources/flowchart_opaque", "comparison_sources/er_blog",
    ]

    static let named = loops + feedback + hubs + crossings + parallelEdges + ports + subgraphs
        + regions + large + elsewhere

    /// All sources that no group names. None of them takes long.
    static func others() throws -> [String] {
        try RepositoryDiagrams.names().filter { !named.contains($0) }
    }
}

final class RepositoryDiagramTests: XCTestCase {

    /// A name without a file would be a diagram that is not checked.
    func testEveryNamedDiagramExists() throws {
        let names = try RepositoryDiagrams.names()
        XCTAssertEqual(names.count, 75)
        XCTAssertEqual(Set(RepositoryGroups.named).count, RepositoryGroups.named.count)
        XCTAssertEqual(Set(RepositoryGroups.named).subtracting(names), [])
    }

    func testOtherDiagramsOfTheBenchmarks() throws {
        try assertDrawable(RepositoryGroups.others().filter { $0.hasPrefix("benches/") })
    }

    func testOtherDiagramsOfTheComparison() throws {
        try assertDrawable(RepositoryGroups.others().filter { !$0.hasPrefix("benches/") })
    }
}

final class LoopDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.loops) }
}

final class FeedbackDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.feedback) }
}

final class HubDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.hubs) }
}

final class CrossingDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.crossings) }
}

final class ParallelEdgeDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.parallelEdges) }
}

final class PortDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.ports) }
}

final class SubgraphDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.subgraphs) }
}

final class RegionDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.regions) }
}

/// A flowchart of 200 nodes takes several times as long as any other source.
final class LargeDiagramTests: XCTestCase {
    func testDiagrams() throws { try assertDrawable(RepositoryGroups.large) }
}

private extension XCTestCase {
    func assertDrawable(_ names: [String]) throws {
        XCTAssertFalse(names.isEmpty)
        for name in names {
            try LayoutChecks.assertDrawable(RepositoryDiagrams.layout(name), name)
        }
    }
}
