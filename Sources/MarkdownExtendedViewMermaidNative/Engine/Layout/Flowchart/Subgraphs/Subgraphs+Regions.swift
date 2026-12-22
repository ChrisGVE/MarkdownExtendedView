// Subgraphs+Regions.swift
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
extension Subgraphs {

    /// Put the parallel regions of each composite state one after the other.
    ///
    /// The composite states are taken in source order. With regions inside a region the
    /// result depends on that order; the Rust renderer takes them in no fixed order.
    static func applyOrthogonalRegionBands(
        _ graph: Graph, nodes: inout SortedMap<String, NodeLayout>, config: LayoutConfig
    ) throws {
        let regionsByParent = try regionsByParent(graph)
        let spacing = config.rankSpacing * 0.6
        let alongX = graph.direction.isHorizontal

        for parent in graph.subgraphs.indices {
            let regions = (regionsByParent[parent] ?? [])
                .compactMap { index in
                    MemberBounds(of: graph.subgraphs[index].nodes, in: nodes).map {
                        (index: index, bounds: $0)
                    }
                }
                .sorted {
                    MemberBounds.isBefore(
                        ($0.bounds.span(alongX: alongX).min, $0.index),
                        ($1.bounds.span(alongX: alongX).min, $1.index)
                    )
                }
            guard regions.count > 1, let first = regions.first else { continue }
            var cursor = first.bounds.span(alongX: alongX).min
            for region in regions {
                let offset = cursor - region.bounds.span(alongX: alongX).min
                nodes.move(graph.subgraphs[region.index].nodes, by: offset, alongX: alongX)
                cursor += region.bounds.extent(alongX: alongX) + spacing
            }
        }
    }

    /// The regions of each composite state, in source order.
    ///
    /// A region belongs to the smallest state that has all of its nodes and more.
    private static func regionsByParent(_ graph: Graph) throws -> [Int: [Int]] {
        let regions = graph.subgraphs.indices.filter { graph.subgraphs[$0].isRegion }
        if regions.isEmpty { return [:] }

        let sets = SubgraphTree.memberSets(of: graph)
        let states = graph.subgraphs.indices.filter { !graph.subgraphs[$0].isRegion }
        var regionsByParent: [Int: [Int]] = [:]
        for region in regions {
            try Task.checkCancellation()
            let set = sets[region]
            let parent = states
                .filter { sets[$0].count > set.count && set.isSubset(of: sets[$0]) }
                .min { (sets[$0].count, $0) < (sets[$1].count, $1) }
            if let parent { regionsByParent[parent, default: []].append(region) }
        }
        return regionsByParent
    }
}
