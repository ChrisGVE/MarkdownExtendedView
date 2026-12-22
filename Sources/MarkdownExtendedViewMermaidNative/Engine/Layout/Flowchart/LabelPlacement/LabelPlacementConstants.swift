// LabelPlacementConstants.swift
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

extension LabelPlacement {
    /// Overlap below this area does not count as overlap.
    static let labelOverlapWideThreshold: Float = 1e-4
    /// Where along a path a label is tried first, as fractions of its length.
    static let labelAnchorFractions: [Float] = [0.5, 0.35, 0.65, 0.2, 0.8]
    /// Anchors closer than this, in position and in direction, are the same.
    static let labelAnchorPositionTolerance: Float = 1
    static let labelAnchorDirectionTolerance: Float = 0.02
    static let labelExtraSegmentAnchors = 6
    static let flowchartLabelClearancePad: Float = 1.5
    /// Two labels of a flowchart closer than this cost something.
    static let flowchartLabelSoftGap: Float = 6
    /// Up to this size, products of coordinates do not overflow, so that conclusions from
    /// the position of rectangles hold for the computed distances as well.
    static let largestReach: Float = 1e15
    /// Least size of a move worth making, along either axis.
    static let minimumMove: Float = 0.2

    /// Factors of the penalty for covering something. A node or the title of a
    /// subgraph is the worst thing to cover, then another label; an edge under a
    /// label is common and often acceptable.
    enum Weight {
        static let nodeOverlap: Float = 1.6
        static let nodeOverlapFlowchart: Float = 2.6
        static let labelOverlap: Float = 1
        static let labelOverlapFlowchart: Float = 1.5
        static let edgeOverlap: Float = 0.45
        static let edgeOverlapFlowchart: Float = 1.15
        static let outside: Float = 1.2
        static let foreignEdgeOverlapFlowchart: Float = 0.9
        static let foreignEdgeTouchFlowchart: Float = 2
        static let softMaxGapFlowchart: Float = 0.85
        static let hardMaxGapFlowchart: Float = 4.5
    }

    /// Distances between a label and its own edge.
    enum OwnEdgeGap {
        static let targetFlowchart: Float = 1.8
        static let softMaxFlowchart: Float = 6
        static let hardMaxFlowchart: Float = 10
        static let hardMaxState: Float = 7
        static let hardMaxClass: Float = 7
        static let hardMaxDefault: Float = 8
        /// At this distance or less the label touches its edge.
        static let touch: Float = 0.35
    }
}
