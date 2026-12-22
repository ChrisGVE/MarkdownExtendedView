// ModernTheme.swift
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
    /// A light slate palette. The starting point of a render unless its options say otherwise.
    static let modern: Theme = {
        let primaryColor = "#F8FAFC"
        let secondaryColor = "#E2E8F0"
        let tertiaryColor = "#FFFFFF"
        return Theme(
            fontFamily: #"Inter, ui-sans-serif, system-ui, -apple-system, "Segoe UI", "DejaVu Sans", "Liberation Sans", sans-serif, "Noto Color Emoji", "Apple Color Emoji", "Segoe UI Emoji""#,
            fontSize: 14.0,
            primaryColor: primaryColor,
            primaryTextColor: "#0F172A",
            primaryBorderColor: "#94A3B8",
            lineColor: "#64748B",
            secondaryColor: secondaryColor,
            tertiaryColor: tertiaryColor,
            edgeLabelBackground: "#FFFFFF",
            clusterBackground: "#F1F5F9",
            clusterBorder: "#CBD5E1",
            background: "#FFFFFF",
            sequenceActorFill: "#F8FAFC",
            sequenceActorBorder: "#94A3B8",
            sequenceActorLine: "#64748B",
            sequenceNoteFill: "#FFF7ED",
            sequenceNoteBorder: "#FDBA74",
            sequenceActivationFill: "#E2E8F0",
            sequenceActivationBorder: "#94A3B8",
            textColor: "#0F172A",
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
            pieTitleTextColor: "#0F172A",
            pieSectionTextSize: 17.0,
            pieSectionTextColor: "#0F172A",
            pieLegendTextSize: 17.0,
            pieLegendTextColor: "#0F172A",
            pieStrokeColor: "#334155",
            pieStrokeWidth: 1.6,
            pieOuterStrokeWidth: 1.6,
            pieOuterStrokeColor: "#CBD5E1",
            pieOpacity: 0.85
        )
    }()
}
