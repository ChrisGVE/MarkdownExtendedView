// InitDirectiveSettings.swift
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

/// Applies a parsed `%%{init: ...}%%` directive to the settings of a render.
///
/// Settings not listed here are ignored, and so is a value of the wrong type:
/// a directive never fails. Text goes through `InjectionFilter` first, because
/// the renderer copies it into the picture.
///
/// Numbers are not limited to a range. A finite number too large for `Float`
/// becomes infinite.
enum InitDirectiveSettings {
    static func apply(_ directive: JSONValue, to config: inout MermaidConfig) {
        applyThemeName(directive["theme"], to: &config.theme)
        if let variables = directive["themeVariables"] {
            applyThemeVariables(variables, to: &config.theme)
        }
        if let ratio = directive["preferredAspectRatio"]?.aspectRatio {
            config.layout.preferredAspectRatio = ratio
        }
        if let flowchart = directive["flowchart"] {
            applyFlowchart(flowchart, to: &config.layout)
        }
        if let algorithm = directive["mindmap"]?["layoutAlgorithm"]?.authorText(for: .attribute) {
            config.layout.mindmap.layoutAlgorithm = algorithm
        }
        config.render.background = config.theme.background
    }

    /// Replace the whole palette, including colours set before the directive.
    /// An unknown name, such as `dark`, changes nothing.
    private static func applyThemeName(_ name: JSONValue?, to theme: inout Theme) {
        guard case .string(let name) = name else { return }
        switch name {
        case "modern": theme = .modern
        case "base", "default", "mermaid": theme = .mermaidDefault
        default: break
        }
    }

    private static func applyThemeVariables(_ variables: JSONValue, to theme: inout Theme) {
        for (key, field) in colorSettings {
            if let color = variables[key]?.authorText(for: .attribute) {
                theme[keyPath: field] = color
            }
        }
        // The border of git tags follows the primary border colour.
        if case .string = variables["primaryBorderColor"] {
            theme.gitTagLabelBorder = theme.primaryBorderColor
        }
        // The family is also written into the style sheet of error pictures.
        if let family = variables["fontFamily"]?.authorText(for: .styleProperty) {
            theme.fontFamily = family
        }
        if let size = variables["fontSize"]?.float {
            theme.fontSize = size
        }
    }

    private static func applyFlowchart(_ flowchart: JSONValue, to layout: inout LayoutConfig) {
        for (key, field) in flowchartNumberSettings {
            if let number = flowchart[key]?.float {
                layout[keyPath: field] = number
            }
        }
        if let passes = flowchart["orderPasses"]?.unsignedInteger {
            layout.flowchart.orderPasses = passes
        }
    }

    /// The colours under `themeVariables`. They are written into attributes only.
    private static let colorSettings: [(key: String, field: WritableKeyPath<Theme, String>)] = [
        ("primaryColor", \.primaryColor),
        ("primaryTextColor", \.primaryTextColor),
        ("primaryBorderColor", \.primaryBorderColor),
        ("lineColor", \.lineColor),
        ("secondaryColor", \.secondaryColor),
        ("tertiaryColor", \.tertiaryColor),
        ("edgeLabelBackground", \.edgeLabelBackground),
        ("clusterBkg", \.clusterBackground),
        ("clusterBorder", \.clusterBorder),
        ("background", \.background),
        ("actorBkg", \.sequenceActorFill),
        ("actorBorder", \.sequenceActorBorder),
        ("actorLine", \.sequenceActorLine),
        ("noteBkg", \.sequenceNoteFill),
        ("noteBorderColor", \.sequenceNoteBorder),
        ("activationBkgColor", \.sequenceActivationFill),
        ("activationBorderColor", \.sequenceActivationBorder),
    ]

    /// The numbers under `flowchart`. The two spacings apply to every diagram
    /// kind that is laid out in ranks.
    private static let flowchartNumberSettings: [(key: String, field: WritableKeyPath<LayoutConfig, Float>)] = [
        ("nodeSpacing", \.nodeSpacing),
        ("rankSpacing", \.rankSpacing),
        ("portPadRatio", \.flowchart.portPadRatio),
        ("portPadMin", \.flowchart.portPadMin),
        ("portPadMax", \.flowchart.portPadMax),
        ("portSideBias", \.flowchart.portSideBias),
    ]
}
