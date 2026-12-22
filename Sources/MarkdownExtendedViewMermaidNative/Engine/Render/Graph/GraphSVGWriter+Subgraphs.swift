// GraphSVGWriter+Subgraphs.swift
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

/// The groups of nodes: subgraphs, namespaces and composite states.
extension GraphSVGWriter {
    func subgraph(_ subgraph: SubgraphLayout) -> SVGMarkup {
        kind == .state ? compositeState(subgraph) : group(subgraph)
    }

    /// A rounded box with its label inside at the top.
    private func group(_ subgraph: SubgraphLayout) -> SVGMarkup {
        let fill = subgraph.style.fill ?? theme.clusterBackground
        let stroke = subgraph.style.stroke ?? theme.clusterBorder
        let strokeWidth = SVGNodeShapes.strokeWidth(subgraph.style.strokeWidth, default: 1.0)
        let hasLabel = Self.hasLabel(subgraph)

        var markup = SVGMarkup()
        if hasLabel || !Self.isInvisible(fill: fill, stroke: stroke, strokeWidth: strokeWidth) {
            markup.append(
                """
                <rect \(rect: Self.frame(of: subgraph)) rx="10" ry="10" \(fill: fill) \(stroke: stroke) \
                stroke-width="\(strokeWidth)"\(dashPattern: subgraph.style.strokeDasharray)/>
                """
            )
        }
        if hasLabel {
            let center = LayoutPoint(
                x: subgraph.x + subgraph.width / 2.0,
                y: subgraph.y + 12.0 + subgraph.labelBlock.height / 2.0
            )
            markup.append(text.block(subgraph.labelBlock, at: center, color: subgraph.style.textColor))
        }
        return markup
    }

    /// A box whose label stands on a band of its own, separated by a line.
    private func compositeState(_ subgraph: SubgraphLayout) -> SVGMarkup {
        let fill = subgraph.style.fill ?? theme.primaryColor
        let stroke = subgraph.style.stroke ?? theme.primaryBorderColor
        let strokeWidth = SVGNodeShapes.strokeWidth(subgraph.style.strokeWidth, default: 1.0)
        let hasLabel = Self.hasLabel(subgraph)
        if !hasLabel, Self.isInvisible(fill: fill, stroke: stroke, strokeWidth: strokeWidth) {
            return SVGMarkup()
        }

        let headerHeight = hasLabel
            ? Float.maximum(subgraph.labelBlock.height + theme.fontSize * 0.75, theme.fontSize * 1.4)
            : 0.0
        var markup = compositeStateBackground(subgraph, fill: fill, stroke: stroke, headerHeight: headerHeight)
        markup.append(
            """
            <rect \(rect: Self.frame(of: subgraph)) rx="6" ry="6" fill="none" \(stroke: stroke) \
            stroke-width="\(strokeWidth)"/>
            """
        )
        if hasLabel {
            let inset = Float.maximum(theme.fontSize * 0.6, subgraph.labelBlock.height * 0.35)
            let start = LayoutPoint(x: subgraph.x + inset, y: subgraph.y + headerHeight / 2.0)
            markup.append(
                text.block(
                    subgraph.labelBlock, at: start, anchor: .start, size: labelFontSize,
                    color: subgraph.style.textColor, weight: .semibold
                )
            )
        }
        return markup
    }

    /// The band of the label, the area below it and the line between the two.
    private func compositeStateBackground(
        _ subgraph: SubgraphLayout, fill: String, stroke: String, headerHeight: Float
    ) -> SVGMarkup {
        let isFilled = fill != "none"
        let headerFill = isFilled ? ColorMath.adjustColor(fill, lightness: -4.0) : "none"
        let bodyFill = isFilled
            ? ColorMath.adjustColor(fill, saturation: -12.0, lightness: 10.0)
            : theme.background
        let bodyY = subgraph.y + headerHeight
        let bodyHeight = Float.maximum(subgraph.height - headerHeight, 0.0)

        var header = Self.frame(of: subgraph)
        header.height = headerHeight
        var body = Self.frame(of: subgraph)
        (body.y, body.height) = (bodyY, bodyHeight)

        var markup = SVGMarkup()
        if headerHeight > 0.0 {
            markup.append("<rect \(rect: header) rx=\"6\" ry=\"6\" \(fill: headerFill) stroke=\"none\"/>")
        }
        if bodyHeight > 0.0 {
            markup.append("<rect \(rect: body) \(fill: bodyFill) stroke=\"none\"/>")
        }
        if headerHeight > 0.0 {
            let left = LayoutPoint(x: subgraph.x, y: bodyY)
            let right = LayoutPoint(x: subgraph.x + subgraph.width, y: bodyY)
            markup.append("<line \(lineFrom: left, to: right) \(stroke: stroke) stroke-width=\"1\"/>")
        }
        return markup
    }

    private static func frame(of subgraph: SubgraphLayout) -> LayoutRect {
        LayoutRect(x: subgraph.x, y: subgraph.y, width: subgraph.width, height: subgraph.height)
    }

    private static func hasLabel(_ subgraph: SubgraphLayout) -> Bool {
        !FloatText.trimmed(subgraph.label[...]).isEmpty
    }

    /// Whether the box of a group is switched off by its style.
    private static func isInvisible(fill: String, stroke: String, strokeWidth: Float) -> Bool {
        fill == "none" && stroke == "none" && strokeWidth <= 0.0
    }
}
