// Policy+Helpers.swift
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

extension FlowchartPolicy {

    /// How many edges a graph has for its nodes, and how far one node dominates it.
    struct DensityProfile {
        var nodeCount: Int
        /// Edges per node.
        var density: Float
        /// Edge ends at the busiest node, per node of the graph.
        var hubRatio: Float

        init(_ graph: Graph) {
            nodeCount = graph.nodes.count
            var degrees: [String: Int] = [:]
            for edge in graph.edges {
                degrees[edge.from, default: 0] += 1
                degrees[edge.to, default: 0] += 1
            }
            let maxDegree = Float(degrees.values.max() ?? 0)
            density = nodeCount > 0 ? Float(graph.edges.count) / Float(nodeCount) : 0
            hubRatio = nodeCount > 0 ? maxDegree / Float(nodeCount) : 0
        }
    }

    /// The factor on the spacing that the node count and the density call for.
    static func spacingScale(
        for profile: DensityProfile, auto: FlowchartAutoSpacingConfig
    ) -> Float? {
        guard auto.enabled, var scale = auto.buckets.first?.scale else { return nil }
        for bucket in auto.buckets where profile.nodeCount >= bucket.minNodes {
            scale = bucket.scale
        }
        return profile.density > auto.densityThreshold
            ? Float.maximum(scale, auto.denseScaleFloor) : scale
    }

    /// Half the mean side of the drawn nodes, raised to `min` and then cut to `max`.
    static func adaptiveSpacing(
        for nodes: SortedMap<String, NodeLayout>, min: Float, max: Float
    ) -> Float {
        var total: Float = 0
        var count = 0
        for (_, node) in nodes where !node.hidden && node.anchorSubgraph == nil {
            total += (node.width + node.height) * 0.5
            count += 1
        }
        guard count > 0 else { return max }
        let average = total / Float(count)
        return Float.minimum(Float.maximum(average * 0.5, min), max)
    }

    /// The least spacing that leaves room for the edge labels, when there are any
    /// long labels or labels at the ends of edges.
    ///
    /// Stops early when the task is cancelled; the result is of no use then.
    static func labelSpacingFloor(_ graph: Graph, theme: Theme, config: LayoutConfig) -> Float? {
        var characterCount = 0
        var labelCount = 0
        var endpointLabeledEdges = 0
        for edge in graph.edges {
            if Task.isCancelled { return nil }
            for label in [edge.label, edge.startLabel, edge.endLabel].compactMap({ $0 }) {
                characterCount += label.unicodeScalars.count
                labelCount += 1
            }
            if edge.startLabel != nil || edge.endLabel != nil { endpointLabeledEdges += 1 }
        }
        guard labelCount > 0 else { return nil }

        let averageCharacters = Float(characterCount) / Float(labelCount)
        let textPressure = clamp((averageCharacters - 10) / 26, 0, 1)
        let endpointPressure = clamp(Float(endpointLabeledEdges) / Float(graph.edges.count), 0, 1)
        let pressure = clamp(textPressure * 0.7 + endpointPressure * 0.3, 0, 1)
        guard pressure > 0 else { return nil }
        return config.flowchart.autoSpacing.minSpacing
            + pressure * Float.maximum(theme.fontSize * 1.1, 8)
    }

    /// Whether following the edges from some node leads back to a node on the way.
    static func hasDirectedCycle(_ graph: Graph) -> Bool {
        var numbering = NodeNumbering(graph.nodes.keys)
        let roots = numbering.ids.indices
        for edge in graph.edges {
            numbering.number(for: edge.from)
            numbering.number(for: edge.to)
        }
        let outgoing = NodeAdjacency(
            nodeCount: numbering.count, links: graph.edges.compactMap(numbering.numberedEdge)
        ).outgoing

        var isVisited = [Bool](repeating: false, count: numbering.count)
        var isOnPath = isVisited
        for root in roots where !isVisited[root] {
            var path = [(node: root, nextEdge: 0)]
            isVisited[root] = true
            isOnPath[root] = true
            while let (node, nextEdge) = path.last {
                guard nextEdge < outgoing[node].count else {
                    isOnPath[node] = false
                    path.removeLast()
                    continue
                }
                path[path.count - 1].nextEdge += 1
                let next = outgoing[node][nextEdge]
                if isOnPath[next] { return true }
                if !isVisited[next] {
                    isVisited[next] = true
                    isOnPath[next] = true
                    path.append((next, 0))
                }
            }
        }
        return false
    }

    static func clamp(_ value: Float, _ low: Float, _ high: Float) -> Float {
        Float.minimum(Float.maximum(value, low), high)
    }
}
