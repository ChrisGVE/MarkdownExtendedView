// SVGDocument.swift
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

/// Writes the parts that every document has around the drawing itself.
enum SVGDocument {
    /// The complete document for `layout`.
    ///
    /// `dimensions` sets the displayed size and takes precedence over the settings.
    /// `drawing` holds the elements of the diagram. Throws when a number in the
    /// document is not finite.
    static func render(
        _ layout: Layout,
        theme: Theme,
        config: LayoutConfig,
        dimensions: SVGCanvas.Size? = nil,
        drawing: SVGMarkup
    ) throws -> String {
        let canvas = SVGCanvas(layout: layout, config: config)
        let box = canvas.viewBox
        let display = DisplaySize(layout: layout, canvas: canvas, config: config, dimensions: dimensions)

        var markup: SVGMarkup = """
            <svg xmlns="http://www.w3.org/2000/svg" \(display.attributes) \
            viewBox="\(box.x) \(box.y) \(box.width) \(box.height)"\(display.style)>
            """
        if case .error = layout.diagram {
            markup.append(SVGStyle.errorPicture(theme: theme))
        }
        markup.append(
            """
            <rect x="\(box.x)" y="\(box.y)" width="\(box.width)" height="\(box.height)" \
            \(fill: theme.background)/>
            """
        )
        markup.append(drawing)
        markup.append("</svg>")
        return try markup.finished()
    }
}

/// The attributes of the root element that say how large it is shown.
private struct DisplaySize {
    /// `width`, and `height` unless the document takes the width it is given.
    let attributes: SVGMarkup
    /// The `style` attribute with a space before it, or nothing.
    let style: SVGMarkup

    init(layout: Layout, canvas: SVGCanvas, config: LayoutConfig, dimensions: SVGCanvas.Size?) {
        var aspectRatio = SVGMarkup()
        if let ratio = config.preferredAspectRatio, ratio.isFinite, ratio > 0.0 {
            aspectRatio = "aspect-ratio: \(ratio, .six);"
        }
        if dimensions == nil, Self.fillsWidth(layout, config: config) {
            attributes = "width=\"100%\""
            style = " style=\"max-width: \(canvas.viewBox.width, .three)px;\(aspectRatio)\""
            return
        }
        let shown: SVGCanvas.Size
        if let dimensions, dimensions.isDrawable {
            shown = dimensions
        } else {
            shown = canvas.size.extended(toRatio: config.preferredAspectRatio)
        }
        attributes = "width=\"\(shown.width)\" height=\"\(shown.height)\""
        style = aspectRatio.isEmpty ? "" : " style=\"\(aspectRatio)\""
    }

    /// Whether the settings ask for the full width available, up to that of the
    /// diagram.
    private static func fillsWidth(_ layout: Layout, config: LayoutConfig) -> Bool {
        switch layout.diagram {
        case .error: return false
        case .gitGraph where config.gitgraph.useMaxWidth: return true
        default: break
        }
        switch layout.kind {
        case .mindmap: return config.mindmap.useMaxWidth
        case .pie: return config.pie.useMaxWidth
        default: return false
        }
    }
}

private extension SVGCanvas.Size {
    /// Whether both sides are positive finite numbers.
    var isDrawable: Bool {
        width.isFinite && height.isFinite && width > 0.0 && height > 0.0
    }
}
