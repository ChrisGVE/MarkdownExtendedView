// Theme.swift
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

/// The colours and font settings of a diagram.
///
/// Colours are CSS strings.
struct Theme: Equatable, Sendable {
    /// CSS font family list.
    var fontFamily: String
    var fontSize: Float
    var primaryColor: String
    var primaryTextColor: String
    var primaryBorderColor: String
    var lineColor: String
    var secondaryColor: String
    var tertiaryColor: String
    var edgeLabelBackground: String
    var clusterBackground: String
    var clusterBorder: String
    var background: String
    var sequenceActorFill: String
    var sequenceActorBorder: String
    var sequenceActorLine: String
    var sequenceNoteFill: String
    var sequenceNoteBorder: String
    var sequenceActivationFill: String
    var sequenceActivationBorder: String
    var textColor: String
    /// Branch colours; always 8.
    var gitColors: [String]
    /// Inverted branch colours, for highlighted commits; always 8.
    var gitInvColors: [String]
    /// Text colours of branch labels; always 8.
    var gitBranchLabelColors: [String]
    var gitCommitLabelColor: String
    var gitCommitLabelBackground: String
    var gitTagLabelColor: String
    var gitTagLabelBackground: String
    var gitTagLabelBorder: String
    /// Slice colours; always 12.
    var pieColors: [String]
    var pieTitleTextSize: Float
    var pieTitleTextColor: String
    var pieSectionTextSize: Float
    var pieSectionTextColor: String
    var pieLegendTextSize: Float
    var pieLegendTextColor: String
    var pieStrokeColor: String
    var pieStrokeWidth: Float
    var pieOuterStrokeWidth: Float
    var pieOuterStrokeColor: String
    var pieOpacity: Float
}
