// SVGStyle.swift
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

/// Writes the inline `<style>` elements.
///
/// The view that shows the diagrams applies a rule only where the element has no
/// attribute for the same property. Give a property by rule or by attribute, never by
/// both.
enum SVGStyle {
    /// The rules of the picture that Mermaid shows in place of a faulty diagram, the
    /// only document whose elements are coloured by class.
    static func errorPicture(theme: Theme) -> SVGMarkup {
        let color = DisplayColor(theme.textColor)
        let opacity: SVGMarkup = color.opacity == 1 ? "" : "fill-opacity:\(color.opacity);"
        return """
            <style>svg{font-family:\(SVGTypeface.regular);font-size:\(theme.fontSize);\
            fill:\(style: color.code);\(opacity)}.error-icon{fill:#552222;}\
            .error-text{fill:#552222;stroke:#552222;}</style>
            """
    }
}
