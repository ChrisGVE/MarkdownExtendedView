// MermaidDefaultTheme.swift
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

extension Theme {
    /// The classic Mermaid palette. A directive selects it as `base`, `default` or `mermaid`.
    static let mermaidDefault: Theme = {
        let primaryColor = "#ECECFF"
        let secondaryColor = "#FFFFDE"
        let tertiaryColor = "#ECECFF"
        return Theme(
            fontFamily: #"'trebuchet ms', verdana, arial, "DejaVu Sans", "Liberation Sans", sans-serif, "Noto Color Emoji", "Apple Color Emoji", "Segoe UI Emoji""#,
            fontSize: 16.0,
            primaryColor: primaryColor,
            primaryTextColor: "#333333",
            primaryBorderColor: "#7B88A8",
            lineColor: "#2F3B4D",
            secondaryColor: secondaryColor,
            tertiaryColor: tertiaryColor,
            edgeLabelBackground: "rgba(248,250,252, 0.92)",
            clusterBackground: "#FFFFDE",
            clusterBorder: "#AAAA33",
            background: "#FFFFFF",
            sequenceActorFill: "#EAEAEA",
            sequenceActorBorder: "#666666",
            sequenceActorLine: "#999999",
            sequenceNoteFill: "#FFF5AD",
            sequenceNoteBorder: "#AAAA33",
            sequenceActivationFill: "#F4F4F4",
            sequenceActivationBorder: "#666666",
            textColor: "#333",
            gitColors: GitColors.branches,
            gitInvColors: GitColors.invertedBranches,
            gitBranchLabelColors: GitColors.branchLabels,
            gitCommitLabelColor: GitColors.commitLabel,
            gitCommitLabelBackground: GitColors.commitLabelBackground,
            gitTagLabelColor: GitColors.tagLabel,
            gitTagLabelBackground: GitColors.tagLabelBackground,
            gitTagLabelBorder: GitColors.tagLabelBorder,
            pieColors: PieColors.derived(
                primary: primaryColor, secondary: secondaryColor, tertiary: tertiaryColor),
            pieTitleTextSize: 25.0,
            pieTitleTextColor: "#333",
            pieSectionTextSize: 17.0,
            pieSectionTextColor: "#333",
            pieLegendTextSize: 17.0,
            pieLegendTextColor: "#333",
            pieStrokeColor: "#000000",
            pieStrokeWidth: 2.0,
            pieOuterStrokeWidth: 2.0,
            pieOuterStrokeColor: "#000000",
            pieOpacity: 0.7
        )
    }()
}
