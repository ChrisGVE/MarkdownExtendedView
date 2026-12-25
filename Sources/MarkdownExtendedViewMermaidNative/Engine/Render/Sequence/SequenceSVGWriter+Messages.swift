// SequenceSVGWriter+Messages.swift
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

/// The messages between participants, with their labels and numbers.
extension SequenceSVGWriter {
    /// The message at `index` with its arrowheads and labels.
    func message(_ message: EdgeLayout, index: Int) -> SVGMarkup {
        let style = message.overrideStyle
        let color = style.stroke ?? theme.lineColor
        let width = SVGNodeShapes.strokeWidth(style.strokeWidth, default: 1.5)
        let dashes = style.dasharray ?? (message.style == .dotted ? "2,2" : nil)
        var markup: SVGMarkup = """
            <path id="\(edgeID: index)" class="edgePath" data-edge-id="\(edgeID: index)" \
            d="\(SVGPathData.polyline(message.points))" fill="none" \(stroke: color) \
            stroke-width="\(width)"\(dashPattern: dashes) stroke-linecap="round" stroke-linejoin="round"/>
            """
        if message.arrowStart {
            markup.append(SVGMarkers.marker(.messageStart, on: message.points, atStart: true, color: color))
        }
        if message.arrowEnd {
            markup.append(SVGMarkers.marker(.messageEnd, on: message.points, atStart: false, color: color))
        }
        markup.append(decorations(of: message, color: color, strokeWidth: width))
        markup.append(labels(of: message, index: index))
        return markup
    }

    private func decorations(of message: EdgeLayout, color: String, strokeWidth: Float) -> SVGMarkup {
        var markup = SVGMarkup()
        func append(_ decoration: EdgeDecoration?, at point: LayoutPoint?, atStart: Bool) {
            guard let decoration, let point else { return }
            let angle = SVGEdgeMarks.angle(along: message.points, atStart: atStart)
            markup.append(
                SVGEdgeMarks.decoration(
                    decoration, at: point, angle: angle, color: color, strokeWidth: strokeWidth, atStart: atStart
                )
            )
        }
        append(message.startDecoration, at: message.points.first, atStart: true)
        append(message.endDecoration, at: message.points.last, atStart: false)
        return markup
    }

    /// The number beside a message.
    func number(_ number: SequenceNumberLayout) -> SVGMarkup {
        let center = LayoutPoint(x: number.x, y: number.y)
        let baseline = LayoutPoint(x: number.x, y: number.y + theme.fontSize * 0.35)
        var markup: SVGMarkup = """
            <circle \(circleAt: center, radius: Float.maximum(theme.fontSize * 0.45, 6.0)) \
            \(fill: theme.sequenceActivationFill) \(stroke: theme.sequenceActivationBorder) stroke-width="1"/>
            """
        // Counting past the largest `Int` goes on in the negative ones, which are the next
        // larger numbers when read without a sign.
        let digits = String(UInt(bitPattern: number.value))
        markup.append(text.line(digits, at: baseline, anchor: .middle, color: theme.primaryTextColor))
        return markup
    }

    // MARK: - Labels

    /// The labels in the middle and at the ends. A label that the layout did not place
    /// goes above the message or beside its end.
    private func labels(of message: EdgeLayout, index: Int) -> SVGMarkup {
        let gap = Float.maximum(theme.fontSize * 0.6, 8.0)
        var markup = SVGMarkup()
        func append(_ label: TextBlock?, at anchor: LayoutPoint?, _ position: SVGLabelBackground.Position) {
            guard let label, let anchor else { return }
            markup.append(background(of: label, at: anchor, position, message: message, index: index))
            let lines = text.block(label, at: anchor, color: message.overrideStyle.labelColor)
            markup.append("<g class=\"edgeLabel\" \(edgeLabel: position, ofEdgeAt: index)>\(lines)</g>")
        }
        func end(_ anchor: LayoutPoint?, atStart: Bool) -> LayoutPoint? {
            anchor ?? LabelPlacement.edgeEndpointLabelPosition(of: message, atStart: atStart, offset: gap)
        }
        if let label = message.label {
            append(label, at: message.labelAnchor ?? Self.place(above: message.points, of: label, gap: gap), .center)
        }
        append(message.startLabel, at: end(message.startLabelAnchor, atStart: true), .start)
        append(message.endLabel, at: end(message.endLabelAnchor, atStart: false), .end)
        return markup
    }

    /// The centre of `label` when it stands above the route `points`.
    private static func place(above points: [LayoutPoint], of label: TextBlock, gap: Float) -> LayoutPoint {
        let start = points.first ?? LayoutPoint(x: 0.0, y: 0.0)
        let end = points.last ?? start
        return LayoutPoint(x: (start.x + end.x) / 2.0, y: start.y - gap - label.height / 2.0)
    }

    /// The box behind a label that the message runs through or passes closely. Nothing
    /// is written for another label, or when the theme has no colour for the box.
    private func background(
        of label: TextBlock, at anchor: LayoutPoint, _ position: SVGLabelBackground.Position,
        message: EdgeLayout, index: Int
    ) -> SVGMarkup {
        guard theme.edgeLabelBackground != "none" else { return SVGMarkup() }
        let isCenter = position == .center
        let padding = isCenter ? EdgeLabelPadding.center(for: .sequence) : EdgeLabelPadding.endpoint(for: .sequence)
        let rect = SVGLabelBackground.rect(
            around: anchor, width: label.width, height: label.height, paddingX: padding.x, paddingY: padding.y
        )
        guard SVGLabelBackground.isVisible(rect, for: position, along: message.points, in: .sequence) else {
            return SVGMarkup()
        }
        let name: StaticString = isCenter ? "sequenceEdgeLabel" : "sequenceEndpointLabel"
        let strokeWidth: StaticString = isCenter ? "0.8" : "0.75"
        return """
            <rect class="edgeLabel \(name)" \(edgeLabel: position, ofEdgeAt: index) \(rect: rect) rx="2" ry="2" \
            \(fill: theme.edgeLabelBackground, opacity: isCenter ? 0.9 : 0.88) \
            \(stroke: theme.primaryBorderColor, opacity: isCenter ? 0.3 : 0.28) stroke-width="\(strokeWidth)"/>
            """
    }
}
