// PlainTheme.swift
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

@testable import MarkdownExtendedViewMermaidNative

extension Theme {
    /// A theme of which only the font matters.
    static func plain(fontSize: Float) -> Theme {
        Theme(
            fontFamily: "sans-serif", fontSize: fontSize,
            primaryColor: "", primaryTextColor: "", primaryBorderColor: "", lineColor: "",
            secondaryColor: "", tertiaryColor: "", edgeLabelBackground: "",
            clusterBackground: "", clusterBorder: "", background: "",
            sequenceActorFill: "", sequenceActorBorder: "", sequenceActorLine: "",
            sequenceNoteFill: "", sequenceNoteBorder: "",
            sequenceActivationFill: "", sequenceActivationBorder: "", textColor: "",
            gitColors: [], gitInvColors: [], gitBranchLabelColors: [],
            gitCommitLabelColor: "", gitCommitLabelBackground: "",
            gitTagLabelColor: "", gitTagLabelBackground: "", gitTagLabelBorder: "",
            pieColors: [], pieTitleTextSize: 0, pieTitleTextColor: "",
            pieSectionTextSize: 0, pieSectionTextColor: "",
            pieLegendTextSize: 0, pieLegendTextColor: "",
            pieStrokeColor: "", pieStrokeWidth: 0,
            pieOuterStrokeWidth: 0, pieOuterStrokeColor: "", pieOpacity: 0
        )
    }
}
