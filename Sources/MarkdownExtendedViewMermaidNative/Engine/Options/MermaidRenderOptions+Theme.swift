// MermaidRenderOptions+Theme.swift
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

import Foundation

extension MermaidRenderOptions {
    /// The base palette with the overrides that `colorOverrideMask` selects.
    ///
    /// The slice colours of pie charts are not derived again from the accent:
    /// they stay those of the base palette. Unknown mask bits are ignored.
    var theme: Theme {
        var theme: Theme
        switch baseTheme {
        case .modern: theme = .modern
        case .mermaidDefault: theme = .mermaidDefault
        }
        if colorOverrideMask.contains(.background) {
            theme.background = Self.cssColor(backgroundRGBA)
        }
        if colorOverrideMask.contains(.foreground) {
            theme.textColor = Self.cssColor(foregroundRGBA)
            theme.lineColor = Self.cssColor(foregroundRGBA)
        }
        if colorOverrideMask.contains(.accent) {
            theme.primaryColor = Self.cssColor(accentRGBA)
        }
        return theme
    }

    /// The settings a render starts from, before a directive in the source.
    ///
    /// A spacing that is not above 0 selects the default. The aspect ratio counts
    /// only when both parts are finite and above 0.
    var config: MermaidConfig {
        var config = MermaidConfig(theme: theme)
        if nodeSpacing > 0 { config.layout.nodeSpacing = nodeSpacing }
        if rankSpacing > 0 { config.layout.rankSpacing = rankSpacing }
        if preferredAspectWidth.isFinite, preferredAspectHeight.isFinite,
           preferredAspectWidth > 0, preferredAspectHeight > 0 {
            config.layout.preferredAspectRatio = preferredAspectWidth / preferredAspectHeight
        }
        return config
    }

    /// `0xRRGGBBAA` as `#RRGGBBAA`.
    private static func cssColor(_ rgba: UInt32) -> String {
        String(format: "#%08X", rgba)
    }
}
