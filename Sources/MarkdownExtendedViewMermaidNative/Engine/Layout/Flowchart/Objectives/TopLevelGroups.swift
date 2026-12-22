// TopLevelGroups.swift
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

/// The nodes of a flowchart by the outermost subgraph they are in, so that a subgraph
/// can be moved as a whole.
struct FlowchartGroups {
    /// The group of each node, by node number; `nil` for a node outside of all groups.
    private var groupOfNode: [Int?]
    /// Node numbers by group. A node listed twice in the source is listed twice here,
    /// and moves twice as far.
    private var nodesOfGroup: [Int: [Int]] = [:]

    /// `nil` when the graph is not a flowchart, has no such subgraph, or has a node that
    /// is in two of them.
    init?(graph: Graph, nodes: NodeBoxes) throws {
        guard graph.kind == .flowchart, !graph.subgraphs.isEmpty else { return nil }
        groupOfNode = [Int?](repeating: nil, count: nodes.boxes.count)
        // Kept by id, because a subgraph can name a node that the layout does not have.
        var groupOfId: [String: Int] = [:]
        for index in try topLevelSubgraphIndices(graph) {
            let subgraph = graph.subgraphs[index]
            if isRegionSubgraph(subgraph) { continue }
            for id in subgraph.nodes {
                if let other = groupOfId.updateValue(index, forKey: id), other != index {
                    return nil
                }
                guard let number = nodes.number(of: id) else { continue }
                groupOfNode[number] = index
                nodesOfGroup[index, default: []].append(number)
            }
        }
        if groupOfId.isEmpty { return nil }
    }

    /// The nodes that move together with `node` to get away from `other`, or `nil` when
    /// the two are not in different groups.
    func nodesToMove(with node: Int, awayFrom other: Int) -> [Int]? {
        guard let group = groupOfNode[node], let otherGroup = groupOfNode[other],
            group != otherGroup
        else { return nil }
        return nodesOfGroup[group]
    }
}

/// The visible nodes of an outermost subgraph and the area they take.
struct VisualGroup {
    /// Ids of the nodes, and their numbers in the same order.
    var nodeIds: [String] = []
    var nodes: [Int] = []
    var main = SpanUnion()
    var cross = SpanUnion()

    /// The groups of `graph` that have a visible node, by their position along the main
    /// axis. There are none when a node is listed twice.
    static func topLevelGroups(
        graph: Graph, nodes: NodeBoxes, horizontal: Bool
    ) throws -> [VisualGroup] {
        let topLevel = try topLevelSubgraphIndices(graph)
        guard topLevel.count >= 2 else { return [] }
        var seen: Set<String> = []
        for index in topLevel {
            for id in graph.subgraphs[index].nodes where !seen.insert(id).inserted { return [] }
        }
        var groups: [VisualGroup] = []
        for index in topLevel where !isRegionSubgraph(graph.subgraphs[index]) {
            var group = VisualGroup()
            for id in graph.subgraphs[index].nodes {
                guard let number = nodes.number(of: id), !nodes.boxes[number].isHidden
                else { continue }
                group.nodeIds.append(id)
                group.nodes.append(number)
                group.main.add(nodes.boxes[number].mainSpan(horizontal: horizontal))
                group.cross.add(nodes.boxes[number].crossSpan(horizontal: horizontal))
            }
            if !group.nodes.isEmpty { groups.append(group) }
        }
        return LabelPlacement.sortedStably(groups, by: \.main.min)
    }
}

/// Whether a subgraph is one of the concurrent regions of a composite state, which the
/// parser names itself and which have no title.
private func isRegionSubgraph(_ subgraph: Subgraph) -> Bool {
    subgraph.label.unicodeScalars.allSatisfy(\.isSpace)
        && subgraph.id?.utf8.starts(with: "__region_".utf8) == true
}

/// Indices of the subgraphs that are not inside another one.
///
/// A subgraph is inside another when that one has all of its nodes and at least one
/// more.
private func topLevelSubgraphIndices(_ graph: Graph) throws -> [Int] {
    let members = graph.subgraphs.map { Set($0.nodes) }
    let bySize = members.indices.sorted { (members[$0].count, $0) < (members[$1].count, $1) }
    var isInside = [Bool](repeating: false, count: members.count)
    for (position, index) in bySize.enumerated() {
        try Task.checkCancellation()
        isInside[index] = bySize[(position + 1)...].contains { other in
            members[other].count > members[index].count
                && members[index].isSubset(of: members[other])
        }
    }
    return members.indices.filter { !isInside[$0] }
}
