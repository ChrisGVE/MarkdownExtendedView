// FlowchartLayoutPlan.swift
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

/// Everything decided about the edges of a flowchart, collected for checks.
///
/// The layout does not read it.
struct FlowchartLayoutPlan: Equatable, Sendable {
    /// Where an edge touches its nodes.
    struct Port: Equatable, Sendable {
        /// Index into `Graph.edges`.
        var edgeIndex: Int
        var from: String
        var to: String
        var info: EdgePortInfo
        var startPoint: LayoutPoint
        var endPoint: LayoutPoint
        var stubLength: Float
    }

    /// The edges between two nodes, each on a lane of its own.
    struct Bundle: Equatable, Sendable {
        var key: EdgePairKey
        var lanes: [Lane]
    }

    struct Lane: Equatable, Sendable {
        var edgeIndex: Int
        var laneIndex: Int
        var laneCount: Int
        var baseOffset: Float
        var crossEdgeOffset: Float
        var effectiveOffset: Float
    }

    struct Route: Equatable, Sendable {
        var edgeIndex: Int
        var points: [LayoutPoint]
        var approachStart: EdgeSide
        var approachEnd: EdgeSide
    }

    struct Label: Equatable, Sendable {
        var edgeIndex: Int
        var label: TextBlock?
        var anchor: LayoutPoint?
        /// Centre of the place reserved for the label while the edges were routed.
        var reservedCenter: LayoutPoint?
    }

    var edgeCount: Int
    var ports: [Port] = []
    /// Sorted by the ids of the two nodes.
    var bundles: [Bundle] = []
    var routes: [Route] = []
    var labels: [Label] = []

    /// Collect the plan of a diagram after routing. An edge with a missing node is
    /// left out.
    static func fromCurrentPipeline(
        _ routing: EdgeRouting, lanes: EdgeLaneAssignments
    ) -> FlowchartLayoutPlan {
        let graph = routing.input.graph
        let config = routing.input.config
        var plan = FlowchartLayoutPlan(edgeCount: graph.edges.count)
        var bundleLanes: [EdgePairKey: [Lane]] = [:]
        for (index, edge) in graph.edges.enumerated() {
            guard let ends = routing.ends[index] else { continue }
            let port = routing.ports[index]
            plan.ports.append(Port(
                edgeIndex: index, from: edge.from, to: edge.to, info: port,
                startPoint: Routing.anchorPoint(node: ends.from, side: port.startSide, offset: port.startOffset),
                endPoint: Routing.anchorPoint(node: ends.to, side: port.endSide, offset: port.endOffset),
                stubLength: Routing.portStubLength(config: config, from: ends.from, to: ends.to)
            ))
            bundleLanes[EdgePairKey(edge), default: []].append(lane(index, port: port, lanes: lanes, config: config))
            plan.routes.append(Route(
                edgeIndex: index, points: routing.paths[index],
                approachStart: port.startSide, approachEnd: port.endSide
            ))
            plan.labels.append(Label(
                edgeIndex: index, label: routing.input.labels.label(at: index),
                anchor: routing.labels.anchors[index], reservedCenter: routing.labels.plans[index]?.center
            ))
        }
        plan.bundles = bundleLanes.map(Bundle.init).sorted { a, b in
            a.key.first == b.key.first
                ? String.isOrderedBefore(a.key.second, b.key.second)
                : String.isOrderedBefore(a.key.first, b.key.first)
        }
        return plan
    }

    private static func lane(
        _ index: Int, port: EdgePortInfo, lanes: EdgeLaneAssignments, config: LayoutConfig
    ) -> Lane {
        let base = EdgeLaneAssignments.laneOffset(
            index: lanes.pairIndex[index], count: lanes.pairTotal[index], config: config
        )
        let cross = lanes.crossEdgeOffsets[index]
        return Lane(
            edgeIndex: index, laneIndex: lanes.pairIndex[index], laneCount: lanes.pairTotal[index],
            baseOffset: base, crossEdgeOffset: cross,
            effectiveOffset: base + cross + EdgeLaneAssignments.portBias(port, config: config)
        )
    }

    /// Whether each edge has a port, a route, a label entry and a lane.
    var isConsistent: Bool {
        ports.count == edgeCount && routes.count == edgeCount && labels.count == edgeCount
            && bundles.reduce(0) { $0 + $1.lanes.count } == edgeCount
    }
}
