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
enum SVGStyle {
    /// The rules of the picture that Mermaid shows in place of a faulty diagram, the
    /// only document whose elements are coloured by class.
    static func errorPicture(theme: Theme) -> SVGMarkup {
        let fontFamily = SVGTextWriter.normalizedFontFamily(theme.fontFamily)
        return """
            <style>svg{font-family:\(style: fontFamily);font-size:\(theme.fontSize);\
            fill:\(style: theme.textColor);}.error-icon{fill:#552222;}\
            .error-text{fill:#552222;stroke:#552222;}</style>
            """
    }
}
