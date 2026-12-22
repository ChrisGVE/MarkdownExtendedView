// SubgraphSpacing+Invariants.swift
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
/// What must be true of the nodes of a flowchart when its passes are done.
extension SubgraphSpacing {

    /// In a debug build, check the nodes and fail when an invariant is broken.
    ///
    /// The failure is an error and not a trap, because a source can cause it: the
    /// passes do not manage to separate every arrangement of subgraphs. A release build
    /// checks nothing and draws such a diagram as it is.
    ///
    /// - Throws: `MermaidError.internalFailure` naming the broken invariant.
    static func debugAssertFlowchartNodeLayoutInvariants(
        _ graph: Graph, nodes: SortedMap<String, NodeLayout>
    ) throws {
        #if DEBUG
        if let violation = try flowchartNodeLayoutViolation(graph, nodes: nodes) {
            throw MermaidError.internalFailure(reason: violation)
        }
        #endif
    }

    /// The first invariant that the nodes of a flowchart break, in words.
    ///
    /// Positions and sizes must be finite. Top-level subgraphs must not overlap, unless
    /// they share members. Other kinds than flowcharts have no invariants.
    static func flowchartNodeLayoutViolation(
        _ graph: Graph, nodes: SortedMap<String, NodeLayout>
    ) throws -> String? {
        guard graph.kind == .flowchart else { return nil }
        for (id, node) in nodes {
            let measures = [
                ("x", node.x), ("y", node.y), ("width", node.width), ("height", node.height),
            ]
            for (name, value) in measures where !value.isFinite {
                return "flowchart node \(id) has non-finite \(name)"
            }
        }

        guard graph.subgraphs.count >= 2 else { return nil }
        let topLevel = try SubgraphTree.topLevelSubgraphIndices(graph)
        if shareMembers(topLevel, graph: graph) { return nil }
        let areas = topLevel.compactMap { index -> (label: String, bounds: MemberBounds)? in
            let subgraph = graph.subgraphs[index]
            guard !subgraph.isRegion else { return nil }
            return MemberBounds(of: subgraph.nodes, in: nodes).map { (subgraph.label, $0) }
        }
        for (position, first) in areas.enumerated() {
            try Task.checkCancellation()
            let other = areas[(position + 1)...].first { other in
                first.bounds.minX < other.bounds.maxX && other.bounds.minX < first.bounds.maxX
                    && first.bounds.minY < other.bounds.maxY
                    && other.bounds.minY < first.bounds.maxY
            }
            if let other {
                return "top-level flowchart subgraphs overlap after node cleanup: "
                    + "\(first.label) vs \(other.label)"
            }
        }
        return nil
    }
}
