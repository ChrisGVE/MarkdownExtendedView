// PieSVGWriter+Labels.swift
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

/// The labels of the slices: the percentage inside, or the name beside the pie.
extension PieSVGWriter {
    /// A label and where it stands.
    struct SliceLabel {
        let text: String
        /// The side of the pie on which the name stands; `nil` for a percentage inside.
        let side: Side?
        /// The middle of the line. The `x` of a name follows from its side instead.
        var position: LayoutPoint
        /// Where the line to a name starts, on the rim of the pie.
        let rim: LayoutPoint
        let lineColor: String
    }

    enum Side {
        case left
        case right
    }

    /// The distance of the names from the rim.
    private var nameDistance: Float {
        Float.maximum(theme.pieSectionTextSize * 1.6, pie.radius * 0.18)
    }

    /// The labels in the order of the slices, with the names on each side spread out.
    func labels() throws -> [SliceLabel] {
        let total = total()
        var labels: [SliceLabel] = []
        for slice in pie.slices where slice.isVisible && total > 0.0 {
            try Task.checkCancellation()
            let share = PieShare(slice, total: total, sliceCount: pie.legend.count)
            if share.percent < config.minPercent { continue }
            labels.append(label(of: slice, share))
        }
        for side in [Side.left, .right] {
            spread(&labels, labels.indices.filter { labels[$0].side == side })
        }
        return labels
    }

    /// The sum of all values. Those that have no slice are in the legend only.
    private func total() -> Float {
        let sum = pie.legend.reduce(Float(0)) { $0 + Float.maximum($1.value, 0.0) }
        return sum > 0.0 ? sum : pie.slices.reduce(Float(0)) { $0 + Float.maximum($1.value, 0.0) }
    }

    private func label(of slice: PieSliceLayout, _ share: PieShare) -> SliceLabel {
        let isOutside = share.hasNameOutside(radius: pie.radius, theme: theme)
        let distance = isOutside ? pie.radius + nameDistance : pie.radius * config.textPosition
        return SliceLabel(
            text: isOutside ? slice.label.lines.joined(separator: " ") : share.percentText,
            side: isOutside ? (share.isOnTheRight ? .right : .left) : nil,
            position: PieShare.point(at: distance, from: pie.center, angle: share.middleAngle),
            rim: PieShare.point(at: pie.radius, from: pie.center, angle: share.middleAngle),
            lineColor: slice.color
        )
    }

    /// Move the labels at `indices` apart, within the height of the pie where they fit.
    private func spread(_ labels: inout [SliceLabel], _ indices: [Int]) {
        let top = pie.center.y - pie.radius * 1.1
        let bottom = pie.center.y + pie.radius * 1.1
        let gap = theme.pieSectionTextSize * 1.2
        let indices = indices.sorted {
            let (first, second) = (labels[$0].position.y, labels[$1].position.y)
            return first == second ? $0 < $1 : first < second
        }
        guard let highest = indices.first, let lowest = indices.last else { return }
        func move(by distance: Float) {
            for index in indices { labels[index].position.y += distance }
        }

        var previous = top - gap
        for index in indices {
            previous = Float.maximum(labels[index].position.y, previous + gap)
            labels[index].position.y = previous
        }
        let overflow = labels[lowest].position.y - bottom
        if overflow > 0.0 { move(by: -overflow) }
        let underflow = top - labels[highest].position.y
        if underflow > 0.0 { move(by: underflow) }
    }

    // MARK: - Drawing

    func label(_ label: SliceLabel) -> SVGMarkup {
        guard let side = label.side else {
            return line(label.text, at: label.position, anchor: .middle)
        }
        let reach = pie.radius + nameDistance
        let start = LayoutPoint(
            x: side == .right ? pie.center.x + reach : pie.center.x - reach, y: label.position.y
        )
        var markup = connector(of: label, to: start, side: side)
        markup.append(background(of: label.text, at: start, side: side))
        markup.append(line(label.text, at: start, anchor: side == .right ? .start : .end))
        return markup
    }

    private func line(_ text: String, at position: LayoutPoint, anchor: SVGTextAnchor) -> SVGMarkup {
        self.text.line(
            text, at: position, anchor: anchor, size: theme.pieSectionTextSize,
            color: theme.pieSectionTextColor, baseline: .middle
        )
    }

    /// The line from the rim of the pie to the name, level at its end.
    private func connector(of label: SliceLabel, to end: LayoutPoint, side: Side) -> SVGMarkup {
        let elbow = side == .right ? end.x - 6.0 : end.x + 6.0
        return """
            <path d="M \(label.rim.x, .two),\(label.rim.y, .two) L \(elbow, .two),\(end.y, .two) \
            L \(end.x, .two),\(end.y, .two)" fill="none" \(stroke: label.lineColor) stroke-width="1"/>
            """
    }

    private func background(of name: String, at start: LayoutPoint, side: Side) -> SVGMarkup {
        let size = theme.pieSectionTextSize
        let (paddingX, paddingY) = (Float.maximum(size * 0.35, 4.0), Float.maximum(size * 0.25, 2.5))
        let width = LayoutText.lineWidth(name, fontSize: size, theme: theme) + paddingX * 2.0
        let height = size + paddingY * 2.0
        let frame = LayoutRect(
            x: side == .right ? start.x - paddingX : start.x - width + paddingX,
            y: start.y - height / 2.0, width: width, height: height
        )
        let color = theme.edgeLabelBackground == "none" ? theme.background : theme.edgeLabelBackground
        return "<rect \(rect: frame) rx=\"2\" ry=\"2\" \(fill: color) stroke=\"none\"/>"
    }
}
