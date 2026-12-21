// RenderConfig.swift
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

/// Size and background of a rendered picture.
struct RenderConfig: Equatable, Sendable {
    var width: Float = 1200.0
    var height: Float = 800.0
    var background = "#FFFFFF"
}

/// The theme and settings that apply to one render.
///
/// An `init` directive in the source changes a copy of this value.
struct MermaidConfig: Equatable, Sendable {
    var theme: Theme
    var layout: LayoutConfig
    var render: RenderConfig

    /// Combine a theme with layout settings, painting the theme's background.
    init(theme: Theme, layout: LayoutConfig = LayoutConfig()) {
        self.theme = theme
        self.layout = layout
        self.render = RenderConfig(background: theme.background)
    }
}
