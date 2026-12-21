// GitGraphConfig.swift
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

/// Settings of git graphs.
///
/// Names containing `Tb` or `Bt` apply to graphs that grow top-down or bottom-up.
struct GitGraphConfig: Equatable, Sendable {
    var diagramPadding: Float = 6.0
    var titleTopMargin: Float = 22.0
    var useMaxWidth = true
    var mainBranchName = "main"
    var mainBranchOrder: Float = 0.0
    var showCommitLabel = true
    var showBranches = true
    var rotateCommitLabel = true
    var parallelCommits = false
    var commitStep: Float = 34.0
    var layoutOffset: Float = 8.0
    var defaultPos: Float = 24.0
    var branchSpacing: Float = 40.0
    var branchSpacingRotateExtra: Float = 32.0
    var branchLabelRotateExtra: Float = 24.0
    var branchLabelTranslateX: Float = -16.0
    var branchLabelBgOffsetX: Float = 3.0
    var branchLabelBgOffsetY: Float = 6.0
    var branchLabelBgPadX: Float = 14.0
    var branchLabelBgPadY: Float = 3.0
    var branchLabelTextOffsetX: Float = 10.0
    var branchLabelTextOffsetY: Float = -1.0
    var branchLabelTbBgOffsetX: Float = 8.0
    var branchLabelTbTextOffsetX: Float = 4.0
    var branchLabelTbOffsetY: Float = 0.0
    var branchLabelBtOffsetY: Float = 0.0
    var branchLabelCornerRadius: Float = 4.0
    /// The theme's font size is used when this is 0.
    var branchLabelFontSize: Float = 0.0
    var branchLabelLineHeight: Float = 1.54
    var textWidthScale: Float = 1.0
    var commitLabelFontSize: Float = 10.0
    var commitLabelLineHeight: Float = 1.2
    var commitLabelOffsetY: Float = 20.0
    var commitLabelBgOffsetY: Float = 10.5
    var commitLabelPadding: Float = 1.5
    var commitLabelBgOpacity: Float = 0.5
    var commitLabelRotateAngle: Float = -45.0
    var commitLabelRotateTranslateXBase: Float = -6.0
    var commitLabelRotateTranslateXScale: Float = 8.0 / 25.0
    var commitLabelRotateTranslateXWidthOffset: Float = 8.0
    var commitLabelRotateTranslateYBase: Float = 8.0
    var commitLabelRotateTranslateYScale: Float = 7.5 / 25.0
    var commitLabelTbTextExtra: Float = 12.0
    var commitLabelTbBgExtra: Float = 16.0
    var commitLabelTbTextOffsetY: Float = -10.0
    var commitLabelTbBgOffsetY: Float = -10.0
    var tagLabelFontSize: Float = 10.0
    var tagLabelLineHeight: Float = 1.2
    var tagTextOffsetY: Float = 13.0
    var tagPolygonOffsetY: Float = 16.0
    var tagSpacingY: Float = 16.0
    var tagPaddingX: Float = 3.0
    var tagPaddingY: Float = 1.5
    var tagHoleRadius: Float = 1.3
    var tagRotateTranslate: Float = 10.0
    var tagTextRotateTranslate: Float = 12.0
    var tagRotateAngle: Float = 45.0
    var tagTextOffsetXTb: Float = 4.0
    var tagTextOffsetYTb: Float = 2.0
    var arrowRerouteRadius: Float = 8.0
    var arrowRadius: Float = 16.0
    var laneSpacing: Float = 8.0
    var laneMaxDepth: Int = 5
    var commitRadius: Float = 8.0
    var mergeRadiusOuter: Float = 7.5
    var mergeRadiusInner: Float = 5.0
    var highlightOuterSize: Float = 16.0
    var highlightInnerSize: Float = 10.0
    var reverseCrossSize: Float = 4.0
    var reverseStrokeWidth: Float = 2.5
    var cherryPickDotRadius: Float = 2.2
    var cherryPickDotOffsetX: Float = 2.5
    var cherryPickDotOffsetY: Float = 1.6
    var cherryPickStemStartOffsetY: Float = 0.8
    var cherryPickStemEndOffsetY: Float = -4.0
    var cherryPickStemStrokeWidth: Float = 0.8
    var cherryPickAccentColor = "#fff"
    var arrowStrokeWidth: Float = 6.0
    var branchStrokeWidth: Float = 0.8
    var branchDasharray = "2"
}
