// SVGEntityBox.swift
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

/// Draws one entity of an entity-relationship diagram: its name on a band, and below
/// it a table with a row for each attribute.
struct SVGEntityBox {
    private let node: NodeLayout
    private let theme: Theme
    private let text: SVGTextWriter
    private let fontSize: Float
    /// Height of a row before rows are pressed together.
    private let lineHeight: Float
    private let entity: EntityLabel
    private let headerHeight: Float
    /// Distance of the table from the left and the right side.
    private let inset: Float

    init(_ node: NodeLayout, theme: Theme, config: LayoutConfig) {
        self.node = node
        self.theme = theme
        text = SVGTextWriter(theme: theme, config: config)
        fontSize = theme.fontSize
        lineHeight = fontSize * config.labelLineHeight
        entity = EntityLabel(lines: node.label.lines)
        headerHeight = entity.attributes.isEmpty
            ? node.height
            : Float.maximum(Float.minimum(lineHeight + fontSize * 0.6, node.height * 0.5), lineHeight + 6.0)
        inset = Float.maximum(fontSize * 0.8, 10.0)
    }

    private var right: Float { node.x + node.width }

    func markup() -> SVGMarkup {
        var frame = LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height)
        var markup: SVGMarkup = """
            <rect \(rect: frame) rx="6.00" ry="6.00" \(fill: node.style.fill ?? theme.background) \
            \(stroke: node.style.stroke ?? theme.primaryBorderColor) \
            stroke-width="\(SVGNodeShapes.strokeWidth(node.style.strokeWidth, default: 1.2))"/>
            """
        frame.height = headerHeight
        markup.append("<rect \(rect: frame) rx=\"6.00\" ry=\"6.00\" \(fill: theme.clusterBackground)/>")
        let center = LayoutPoint(x: node.x + node.width / 2.0, y: node.y + headerHeight / 2.0)
        markup.append(line(entity.title, at: center, anchor: .middle, color: theme.primaryTextColor))
        if !entity.attributes.isEmpty {
            markup.append(table())
        }
        return markup
    }

    /// A single line of text with its middle at the height of `position`.
    private func line(
        _ line: String, at position: LayoutPoint, anchor: SVGTextAnchor, color: String
    ) -> SVGMarkup {
        text.block(TextBlock(lines: [line], width: 0, height: 0), at: position, anchor: anchor, color: color)
    }

    private func gridLine(from start: LayoutPoint, to end: LayoutPoint, opacity: Float) -> SVGMarkup {
        "<line \(lineFrom: start, to: end) \(stroke: theme.clusterBorder, opacity: opacity) stroke-width=\"1.0\"/>"
    }

    private func gridRow(at y: Float, opacity: Float) -> SVGMarkup {
        gridLine(from: LayoutPoint(x: node.x, y: y), to: LayoutPoint(x: right, y: y), opacity: opacity)
    }

    // MARK: - Table

    private func table() -> SVGMarkup {
        let top = node.y + headerHeight
        let typeColumn = typeColumnX()
        var markup = gridRow(at: top, opacity: 0.6)
        if let typeColumn {
            let start = LayoutPoint(x: typeColumn, y: top)
            let end = LayoutPoint(x: typeColumn, y: node.y + node.height)
            markup.append(gridLine(from: start, to: end, opacity: 0.45))
        }

        let rowCount = Float(entity.attributes.count)
        let height = Float.maximum(node.height - headerHeight, lineHeight)
        let rowHeight = rowCount * lineHeight > height ? height / rowCount : lineHeight
        for (index, attribute) in entity.attributes.enumerated() {
            if Task.isCancelled { break }
            let rowTop = top + Float(index) * rowHeight
            if index > 0 {
                markup.append(gridRow(at: rowTop, opacity: 0.35))
            }
            markup.append(row(attribute, centerY: rowTop + rowHeight / 2.0, showsType: typeColumn != nil))
        }
        return markup
    }

    /// The keys, the name and, at the right side, the type of an attribute.
    private func row(_ attribute: EntityLabel.Attribute, centerY: Float, showsType: Bool) -> SVGMarkup {
        var markup = SVGMarkup()
        var x = node.x + inset
        for key in attribute.keys.prefix(2) {
            markup.append(badge(key, x: x, centerY: centerY))
            x += badgeWidth(key) + fontSize * 0.4
        }
        let start = LayoutPoint(x: x, y: centerY)
        markup.append(line(attribute.name, at: start, anchor: .start, color: theme.primaryTextColor))
        if showsType, !attribute.dataType.isEmpty {
            let end = LayoutPoint(x: right - inset, y: centerY)
            markup.append(line(attribute.dataType, at: end, anchor: .end, color: theme.lineColor))
        }
        return markup
    }

    /// Where the column of the types begins, or `nil` when there is no room for one.
    private func typeColumnX() -> Float? {
        var (typeWidth, nameWidth, keysWidth): (Float, Float, Float) = (0.0, 0.0, 0.0)
        for attribute in entity.attributes {
            if Task.isCancelled { return nil }
            typeWidth = Float.maximum(typeWidth, width(of: attribute.dataType) ?? 0.0)
            nameWidth = Float.maximum(nameWidth, width(of: attribute.name) ?? 0.0)
            var badges: Float = 0.0
            for key in attribute.keys.prefix(2) {
                badges += badgeWidth(key) + fontSize * 0.4
            }
            if badges > 0.0 { badges -= fontSize * 0.4 }
            keysWidth = Float.maximum(keysWidth, badges)
        }
        guard typeWidth > 0.0 else { return nil }

        let available = Float.maximum(node.width - inset * 2.0, fontSize * 4.0)
        let columnWidth = Float.maximum(
            Float.minimum(typeWidth + fontSize * 0.9 * 2.0, available * 0.45),
            Float.maximum(fontSize * 2.8, 36.0)
        )
        let nameSpace = Float.minimum(nameWidth + fontSize * 0.6, available * 0.7)
        let x = Float.maximum(right - inset - columnWidth, node.x + inset + keysWidth + nameSpace)
        return x < right - inset - 8.0 ? x : nil
    }

    private func width(of line: String, size: Float? = nil) -> Float? {
        TextMeasurer.shared.width(of: line, fontSize: size ?? fontSize, fontFamily: theme.fontFamily)
    }

    // MARK: - Keys

    private func badgeWidth(_ key: EntityLabel.Key) -> Float {
        (width(of: key.rawValue, size: fontSize * 0.72) ?? fontSize * 0.9) + Float.maximum(fontSize * 0.45, 4.0) * 2.0
    }

    /// The short name of a key on a coloured pill.
    private func badge(_ key: EntityLabel.Key, x: Float, centerY: Float) -> SVGMarkup {
        let height = Float.maximum(fontSize * 0.9, 10.0)
        let frame = LayoutRect(x: x, y: centerY - height / 2.0, width: badgeWidth(key), height: height)
        let corner = Float.maximum(height / 2.0, 4.0)
        let baseline = LayoutPoint(x: x + frame.width / 2.0, y: centerY + fontSize * 0.26)
        let name = text.line(
            key.rawValue, at: baseline, anchor: .middle, size: fontSize * 0.72, color: "#FFFFFF", weight: .semibold
        )
        return "<rect \(rect: frame) rx=\"\(corner, .two)\" ry=\"\(corner, .two)\" \(fill: key.color)/>\(name)"
    }
}

private extension EntityLabel.Key {
    var color: String {
        switch self {
        case .primary: return "#1D4ED8"
        case .foreign: return "#0F766E"
        case .unique: return "#7C3AED"
        }
    }
}
