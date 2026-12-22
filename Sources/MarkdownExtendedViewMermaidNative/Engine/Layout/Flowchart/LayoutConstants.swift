// LayoutConstants.swift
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

/// Fixed proportions of the node-and-edge layout, named as in the Rust renderer.
///
/// A name ending in `Scale` or `Ratio` is a factor, applied to the font size, a
/// label's size or a spacing setting. The others are lengths in user units, or counts.
enum LayoutConstants {
    /// Least space between the drawing and the edge of the picture.
    static let layoutBoundaryPad: Float = 8

    // MARK: Preferred width-to-height ratio

    static let preferredAspectTolerance: Float = 0.02
    static let preferredAspectMaxExpansion: Float = 24
    static let preferredAspectMaxPasses = 6

    // MARK: State diagrams

    static let stateMarkerFontScale: Float = 0.75
    static let stateMarkerMinSize: Float = 10
    static let stateDefaultHeightScale: Float = 2.4
    static let stateMarkerDiv: Float = 3
    static let stateMarkerMinScale: Float = 0.5
    static let stateMarkerMaxScale: Float = 0.95
    static let stateNotePadXScale: Float = 0.75
    static let stateNotePadYScale: Float = 0.5
    static let stateNoteGapScale: Float = 0.9
    static let stateNoteGapMin: Float = 10
    static let statePadXScale: Float = 0.9
    static let statePadYScale: Float = 0.65
    static let statePadXLabelRatio: Float = 0.12
    static let statePadYLabelRatio: Float = 0.22
    static let stateRankSpacingBoost: Float = 25

    // MARK: Subgraph padding

    static let flowchartPadMain: Float = 40
    static let flowchartPadCross: Float = 30
    static let flowchartPortRouteBiasRatio: Float = 0.5
    static let flowchartPortRouteBiasMaxRatio: Float = 0.8
    static let stateSubgraphBasePad: Float = 16
    static let genericSubgraphBasePad: Float = 24
    static let subgraphLabelGapFlowchart: Float = 6
    static let subgraphLabelGapGeneric: Float = 8
    static let stateSubgraphTopLabelScale: Float = 0.75
    static let stateSubgraphTopMinScale: Float = 1.4

    // MARK: Node shapes

    static let diamondScale: Float = 0.95
    static let forkJoinMinWidth: Float = 50
    static let forkJoinHeightScale: Float = 0.4
    static let forkJoinMinHeight: Float = 8
    static let circleEmptyHeightScale: Float = 1.4
    static let circleEmptyMinSize: Float = 14
    static let roundRectWidthScale: Float = 1.1
    static let roundRectHeightScale: Float = 1.05
    static let cylinderScale: Float = 1.1
    static let hexagonWidthScale: Float = 1.2
    static let hexagonHeightScale: Float = 1.1
    static let trapezoidWidthScale: Float = 1.2
    static let classMinHeightScale: Float = 6.5

    // MARK: Making room for edge labels

    static let edgeLabelPadScale: Float = 0.35
    static let endpointLabelPadScale: Float = 0.2
    static let dualEndpointExtraPadScale: Float = 0.45
    static let edgeRelaxStepMin: Float = 24
    static let edgeRelaxGapTolerance: Float = 0.5
    static let maxMainGapFactor: Float = 6
    /// A flowchart edge label of at least this many characters is wrapped narrowly.
    static let flowchartEdgeLabelWrapTriggerChars = 34
    static let flowchartEdgeLabelWrapMaxChars = 18

    // MARK: Moving overlapping nodes apart

    static let overlapResolvePasses = 6
    static let overlapMinGapRatio: Float = 0.2
    static let overlapMinGapFloor: Float = 4
    static let overlapCenterThreshold: Float = 0.5

    // MARK: Spacing of subgraphs and parallel edges

    static let subgraphDesiredGapRatio: Float = 1.6
    static let minNodeSpacingFloor: Float = 16
    static let edgeOccupancyCellRatio: Float = 0.6
    static let multiEdgeOffsetRatio: Float = 0.35
}
