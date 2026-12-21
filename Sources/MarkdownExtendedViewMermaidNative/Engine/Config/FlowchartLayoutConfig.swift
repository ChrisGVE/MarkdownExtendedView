// FlowchartLayoutConfig.swift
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

/// Settings of the layered layout used by flowcharts and the kinds built on it.
struct FlowchartLayoutConfig: Equatable, Sendable {
    /// Sweeps made to reduce edge crossings.
    var orderPasses: Int = 4
    var portPadRatio: Float = 0.2
    var portPadMin: Float = 4.0
    var portPadMax: Float = 30.0
    var portSideBias: Float = 0.0
    var autoSpacing: FlowchartAutoSpacingConfig = FlowchartAutoSpacingConfig()
    var routing: FlowchartRoutingConfig = FlowchartRoutingConfig()
    var objective: FlowchartObjectiveConfig = FlowchartObjectiveConfig()
}

/// Settings of the passes that improve a finished rank assignment.
struct FlowchartObjectiveConfig: Equatable, Sendable {
    var enabled = true
    var maxAspectRatio: Float = 9.0
    var wrapMinGroups: Int = 4
    var wrapMainGapScale: Float = 1.15
    var wrapCrossGapScale: Float = 1.35
    var edgeRelaxPasses: Int = 6
    var edgeGapFloorRatio: Float = 0.55
    var edgeLabelWeight: Float = 0.9
    var endpointLabelWeight: Float = 0.75
    var backedgeCrossWeight: Float = 0.65
}

/// Settings that tighten the spacing of large or dense graphs.
struct FlowchartAutoSpacingConfig: Equatable, Sendable {
    var enabled = true
    var minSpacing: Float = 24.0
    var densityThreshold: Float = 1.5
    var denseScaleFloor: Float = 0.7
    /// Scales by node count, in increasing order of `minNodes`.
    var buckets: [FlowchartAutoSpacingBucket] = [
        FlowchartAutoSpacingBucket(minNodes: 0, scale: 1.0),
        FlowchartAutoSpacingBucket(minNodes: 50, scale: 0.75),
        FlowchartAutoSpacingBucket(minNodes: 80, scale: 0.6),
        FlowchartAutoSpacingBucket(minNodes: 120, scale: 0.45),
        FlowchartAutoSpacingBucket(minNodes: 160, scale: 0.3),
    ]
}

/// The spacing scale for graphs of at least `minNodes` nodes.
struct FlowchartAutoSpacingBucket: Equatable, Sendable {
    var minNodes: Int
    var scale: Float
}

/// Settings of the grid router that draws edges around nodes.
struct FlowchartRoutingConfig: Equatable, Sendable {
    var enableGridRouter = true
    var gridCell: Float = 16.0
    var turnPenalty: Float = 0.6
    var occupancyWeight: Float = 1.2
    var maxSteps: Int = 160_000
    var snapPortsToGrid = true
}
