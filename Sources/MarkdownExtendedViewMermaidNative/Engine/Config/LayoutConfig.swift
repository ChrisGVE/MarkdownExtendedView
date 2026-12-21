// LayoutConfig.swift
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

/// Settings that steer the layout of every diagram kind.
///
/// The defaults are those of Mermaid as reproduced by this engine.
struct LayoutConfig: Equatable, Sendable {
    var nodeSpacing: Float = 50.0
    var rankSpacing: Float = 50.0
    var nodePaddingX: Float = 30.0
    var nodePaddingY: Float = 15.0
    /// Line height as a multiple of the font size.
    var labelLineHeight: Float = 1.5
    /// Width at which a label wraps, in average characters.
    var maxLabelWidthChars: Int = 22
    /// Width divided by height to aim for, when set.
    var preferredAspectRatio: Float?
    /// Measure ASCII text with calibrated factors instead of glyph advances.
    var fastTextMetrics = false
    var mindmap: MindmapConfig = MindmapConfig()
    var gitgraph: GitGraphConfig = GitGraphConfig()
    var pie: PieConfig = PieConfig()
    var flowchart: FlowchartLayoutConfig = FlowchartLayoutConfig()
    var timeline: TimelineConfig = TimelineConfig()

    /// Line height of class diagram members, tighter than that of other labels.
    var classLabelLineHeight: Float {
        labelLineHeight * 0.85
    }
}

/// Settings of timelines.
struct TimelineConfig: Equatable, Sendable {
    /// Direction token used when the source gives none.
    var direction = "LR"
}

/// What a pie chart source produces.
enum PieRenderMode: Equatable, Sendable {
    /// The picture Mermaid shows for a syntax error.
    case error
    case chart
}

/// Settings of pie charts, and of the error picture that can replace them.
struct PieConfig: Equatable, Sendable {
    var renderMode: PieRenderMode = .chart
    var useMaxWidth = true
    /// Distance of slice labels from the centre, as a fraction of the radius.
    var textPosition: Float = 0.75
    var height: Float = 360.0
    var margin: Float = 28.0
    var legendRectSize: Float = 14.0
    var legendSpacing: Float = 3.0
    var legendHorizontalMultiplier: Float = 10.0
    /// Slices below this percentage are left out.
    var minPercent: Float = 1.0
    var errorMessage = "Syntax error in text"
    var errorVersion = "11.12.2"
    var errorViewboxWidth: Float = 2412.0
    var errorViewboxHeight: Float = 512.0
    var errorRenderWidth: Float = 512.0
    /// Height of the error picture; derived from the view box when unset.
    var errorRenderHeight: Float?
    var errorTextX: Float = 1440.0
    var errorTextY: Float = 250.0
    var errorTextSize: Float = 150.0
    var errorVersionX: Float = 1250.0
    var errorVersionY: Float = 400.0
    var errorVersionSize: Float = 100.0
    var iconScale: Float = 1.0
    var iconTx: Float = 0.0
    var iconTy: Float = 0.0
}
