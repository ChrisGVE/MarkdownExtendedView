// GitColors.swift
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

/// The git graph colours, shared by both built-in palettes.
///
/// The strings are written with the digits Mermaid emits, and must not be
/// normalised: the renderer copies most of them into the picture unchanged.
enum GitColors {
    static let branches = [
        "hsl(240, 100%, 46.2745098039%)",
        "hsl(60, 100%, 43.5294117647%)",
        "hsl(80, 100%, 46.2745098039%)",
        "hsl(210, 100%, 46.2745098039%)",
        "hsl(180, 100%, 46.2745098039%)",
        "hsl(150, 100%, 46.2745098039%)",
        "hsl(300, 100%, 46.2745098039%)",
        "hsl(0, 100%, 46.2745098039%)",
    ]

    static let invertedBranches = [
        "hsl(60, 100%, 3.7254901961%)",
        "rgb(0, 0, 160.5)",
        "rgb(48.8333333334, 0, 146.5000000001)",
        "rgb(146.5000000001, 73.2500000001, 0)",
        "rgb(146.5000000001, 0, 0)",
        "rgb(146.5000000001, 0, 73.2500000001)",
        "rgb(0, 146.5000000001, 0)",
        "rgb(0, 146.5000000001, 146.5000000001)",
    ]

    static let branchLabels = [
        "#ffffff",
        "black",
        "black",
        "#ffffff",
        "black",
        "black",
        "black",
        "black",
    ]

    static let commitLabel = "#000021"
    static let commitLabelBackground = "#ffffde"
    static let tagLabel = "#131300"
    static let tagLabelBackground = "#ECECFF"
    static let tagLabelBorder = "hsl(240, 60%, 86.2745098039%)"
}
