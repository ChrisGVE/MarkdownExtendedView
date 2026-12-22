// GraphSVGWriter+EdgeLabels.swift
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

/// The labels in the middle and at the ends of edges.
extension GraphSVGWriter {
    func labels(of edge: EdgeLayout, index: Int) -> SVGMarkup {
        var markup = SVGMarkup()
        func append(_ label: TextBlock?, at anchor: LayoutPoint?, _ position: SVGLabelBackground.Position) {
            guard let label, let anchor else { return }
            markup.append(background(of: label, at: anchor, position, edge: edge, index: index))
            let lines = text.block(label, at: anchor, size: labelFontSize, color: edge.overrideStyle.labelColor)
            markup.append(
                "<g class=\"edgeLabel\" \(edgeLabel: position, ofEdgeAt: index)>\(lines)</g>"
            )
        }
        append(edge.label, at: edge.labelAnchor, .center)
        append(edge.startLabel, at: edge.startLabelAnchor, .start)
        append(edge.endLabel, at: edge.endLabelAnchor, .end)
        return markup
    }

    /// The box behind a label that its edge runs through. Nothing is written when the
    /// label keeps clear of the edge or the theme has no colour for the box.
    private func background(
        of label: TextBlock, at anchor: LayoutPoint, _ position: SVGLabelBackground.Position,
        edge: EdgeLayout, index: Int
    ) -> SVGMarkup {
        guard theme.edgeLabelBackground != "none" else { return SVGMarkup() }
        // Labels are measured at the size of the theme.
        let scale = kind == .state ? Float.minimum(labelFontSize / theme.fontSize, 1.0) : 1.0
        let padding = position == .center ? EdgeLabelPadding.center(for: kind) : EdgeLabelPadding.endpoint(for: kind)
        let rect = SVGLabelBackground.rect(
            around: anchor, width: label.width * scale, height: label.height * scale,
            paddingX: padding.x, paddingY: padding.y
        )
        guard SVGLabelBackground.isVisible(rect, for: position, along: edge.points, in: kind) else {
            return SVGMarkup()
        }
        let opacity = backgroundOpacity
        return """
            <rect \(edgeLabel: position, ofEdgeAt: index) \(rect: rect) rx="2" ry="2" \
            \(fill: theme.edgeLabelBackground, opacity: opacity.fill) \
            \(stroke: theme.primaryBorderColor, opacity: opacity.stroke) stroke-width="0.8"/>
            """
    }

    private var backgroundOpacity: (fill: Float, stroke: Float) {
        switch kind {
        case .state: return (0.7, 0.25)
        case .flowchart: return (0.95, 0.45)
        default: return (0.85, 0.35)
        }
    }
}

private extension SVGMarkup.StringInterpolation {
    /// The attributes that say which label of which edge an element belongs to.
    mutating func appendInterpolation(edgeLabel position: SVGLabelBackground.Position, ofEdgeAt index: Int) {
        let name: StaticString
        switch position {
        case .center: name = "center"
        case .start: name = "start"
        case .end: name = "end"
        }
        appendInterpolation("data-edge-id=\"\(edgeID: index)\" data-label-kind=\"\(name)\"" as SVGMarkup)
    }
}
