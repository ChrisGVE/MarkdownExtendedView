// MindmapConfig.swift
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

/// Settings of mindmaps.
///
/// The colour lists are indexed by section and wrap around.
struct MindmapConfig: Equatable, Sendable {
    var useMaxWidth = true
    var padding: Float = 9.853
    var maxNodeWidth: Float = 200.0
    var layoutAlgorithm = "cose-bilkent"
    var nodeSpacing: Float = 50.0
    var rankSpacing: Float = 50.0
    var nodeSpacingMultiplier: Float = 1.0
    var rankSpacingMultiplier: Float = 1.07
    var textWidthScale: Float = 1.0
    var roundedPadding: Float = 15.0
    var rectPadding: Float = 10.0
    var circlePadding: Float = 10.271
    var hexagonPaddingMultiplier: Float = 2.0
    var defaultCornerRadius: Float = 5.0
    var edgeDepthBaseWidth: Float = 17.0
    var edgeDepthStep: Float = -3.0
    var dividerLineWidth: Float = 3.0
    var sectionColors: [String] = MindmapSectionColors.fills
    var sectionLabelColors: [String] = MindmapSectionColors.labels
    var sectionLineColors: [String] = MindmapSectionColors.lines
    /// Fill of the root node; taken from the theme when unset.
    var rootFill: String?
    /// Text colour of the root node; taken from the theme when unset.
    var rootText: String?
}

/// The default section colours of mindmaps.
enum MindmapSectionColors {
    static let fills = [
        "hsl(240, 100%, 76.2745098039%)",
        "hsl(60, 100%, 73.5294117647%)",
        "hsl(80, 100%, 76.2745098039%)",
        "hsl(270, 100%, 76.2745098039%)",
        "hsl(300, 100%, 76.2745098039%)",
        "hsl(330, 100%, 76.2745098039%)",
        "hsl(0, 100%, 76.2745098039%)",
        "hsl(30, 100%, 76.2745098039%)",
        "hsl(90, 100%, 76.2745098039%)",
        "hsl(150, 100%, 76.2745098039%)",
        "hsl(180, 100%, 76.2745098039%)",
        "hsl(210, 100%, 76.2745098039%)",
    ]

    static let lines = [
        "hsl(60, 100%, 86.2745098039%)",
        "hsl(240, 100%, 83.5294117647%)",
        "hsl(260, 100%, 86.2745098039%)",
        "hsl(90, 100%, 86.2745098039%)",
        "hsl(120, 100%, 86.2745098039%)",
        "hsl(150, 100%, 86.2745098039%)",
        "hsl(180, 100%, 86.2745098039%)",
        "hsl(210, 100%, 86.2745098039%)",
        "hsl(270, 100%, 86.2745098039%)",
        "hsl(330, 100%, 86.2745098039%)",
        "hsl(0, 100%, 86.2745098039%)",
        "hsl(30, 100%, 86.2745098039%)",
    ]

    static let labels = [
        "#ffffff",
        "black",
        "black",
        "#ffffff",
        "black",
        "black",
        "black",
        "black",
        "black",
        "black",
        "black",
        "black",
    ]
}
