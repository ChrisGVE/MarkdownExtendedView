// SVGTextWriter.swift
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

/// Which part of a text its `x` coordinate gives.
enum SVGTextAnchor: Sendable {
    case start
    case middle
    case end

    fileprivate var keyword: StaticString {
        switch self {
        case .start: return "start"
        case .middle: return "middle"
        case .end: return "end"
        }
    }
}

/// The weights that diagrams use beside the normal one.
enum SVGFontWeight: Sendable {
    case semibold
    case bold

    fileprivate var keyword: StaticString {
        switch self {
        case .semibold: return "600"
        case .bold: return "bold"
        }
    }
}

/// Writes the `<text>` elements of one diagram in the font of its theme.
struct SVGTextWriter {
    /// The value of the `font-family` attribute.
    let fontFamily: SVGMarkup
    /// Colour of text that is given none.
    let defaultColor: String
    let fontSize: Float
    /// Line height of labels, as a multiple of the font size.
    private let lineHeightFactor: Float
    /// Line height of the labels that `nodeLabel` writes, in user units.
    private let memberLineHeight: Float
    /// Distance of the members in `nodeLabel` from the left edge of the node.
    private let memberInset: Float
    /// Colour of divider lines on a node without a stroke of its own.
    private let dividerColor: String

    init(theme: Theme, config: LayoutConfig) {
        fontFamily = "\(attribute: Self.normalizedFontFamily(theme.fontFamily))"
        defaultColor = theme.primaryTextColor
        fontSize = theme.fontSize
        lineHeightFactor = config.labelLineHeight
        memberLineHeight = theme.fontSize * config.classLabelLineHeight
        memberInset = Float.maximum(config.nodePaddingX, 10.0)
        dividerColor = theme.primaryBorderColor
    }

    /// A label of one or more lines.
    ///
    /// `position.y` is the middle of the label, or the baseline of its first line
    /// when `onBaseline` is set. The size and the colour default to those of the
    /// theme.
    func block(
        _ label: TextBlock,
        at position: LayoutPoint,
        anchor: SVGTextAnchor = .middle,
        size: Float? = nil,
        color: String? = nil,
        weight: SVGFontWeight? = nil,
        onBaseline: Bool = false
    ) -> SVGMarkup {
        let size = size ?? fontSize
        let totalHeight = Float(label.lines.count) * size * lineHeightFactor
        let baseline = onBaseline ? position.y : position.y - totalHeight / 2.0 + size

        var markup = opening(
            at: LayoutPoint(x: position.x, y: baseline),
            anchor: anchor, size: size, color: color ?? defaultColor, weight: weight
        )
        let lineHeight = size * lineHeightFactor
        for (index, line) in label.lines.enumerated() {
            let step: Float = index == 0 ? 0.0 : lineHeight
            let shown = Self.isDivider(line) ? "" : line
            markup.append("<tspan x=\"\(position.x, .two)\" dy=\"\(step, .two)\">\(text: shown)</tspan>")
        }
        markup.append("</text>")
        return markup
    }

    /// One line of text, with its baseline at `position.y`.
    func line(
        _ text: String,
        at position: LayoutPoint,
        anchor: SVGTextAnchor,
        size: Float? = nil,
        color: String
    ) -> SVGMarkup {
        var markup = opening(at: position, anchor: anchor, size: size ?? fontSize, color: color)
        markup.append("\(text: text)</text>")
        return markup
    }

    /// The start tag of a `<text>` element.
    private func opening(
        at position: LayoutPoint,
        anchor: SVGTextAnchor,
        size: Float,
        color: String,
        weight: SVGFontWeight? = nil
    ) -> SVGMarkup {
        var tag: SVGMarkup = """
            <text x="\(position.x, .two)" y="\(position.y, .two)" text-anchor="\(anchor.keyword)" \
            font-family="\(fontFamily)" font-size="\(size)" fill="\(attribute: color)"
            """
        if let weight {
            tag.append(" font-weight=\"\(weight.keyword)\"")
        }
        tag.append(">")
        return tag
    }
}

// MARK: - Labels with dividers

extension SVGTextWriter {
    /// A line of a label with its position, counted from 0, among all lines.
    struct NumberedLine {
        let index: Int
        let text: String
    }

    /// Lines of a label that keep the place they have in it.
    ///
    /// `firstBaseline` is the baseline of line 0, whether or not `lines` holds it.
    /// `boldPosition` counts within `lines`.
    func lines(
        _ lines: [NumberedLine],
        x: Float,
        firstBaseline: Float,
        lineHeight: Float,
        anchor: SVGTextAnchor,
        color: String,
        boldPosition: Int? = nil
    ) -> SVGMarkup {
        guard let first = lines.first else { return SVGMarkup() }
        let baseline = firstBaseline + Float(first.index) * lineHeight
        var markup = opening(at: LayoutPoint(x: x, y: baseline), anchor: anchor, size: fontSize, color: color)
        var previousIndex = first.index
        for (position, line) in lines.enumerated() {
            let step = Float(line.index - previousIndex) * lineHeight
            let weight: SVGMarkup = position == boldPosition ? " font-weight=\"600\"" : ""
            markup.append("<tspan x=\"\(x, .two)\" dy=\"\(step, .two)\"\(weight)>\(text: line.text)</tspan>")
            previousIndex = line.index
        }
        markup.append("</text>")
        return markup
    }

    /// The label of a node whose first divider parts a title from its members.
    ///
    /// The title is centred with its last line bold, and the members start at the
    /// left. A label without a divider is centred as a whole.
    func nodeLabel(_ node: NodeLayout, color: String? = nil) -> SVGMarkup {
        let firstBaseline = firstBaseline(of: node, lineHeight: memberLineHeight)
        let numbered = node.label.lines.enumerated().map { NumberedLine(index: $0.offset, text: $0.element) }

        func write(_ part: [NumberedLine], x: Float, anchor: SVGTextAnchor, boldPosition: Int?) -> SVGMarkup {
            lines(
                part, x: x, firstBaseline: firstBaseline, lineHeight: memberLineHeight,
                anchor: anchor, color: color ?? defaultColor, boldPosition: boldPosition
            )
        }

        let centerX = node.x + node.width / 2.0
        guard let divider = numbered.first(where: { Self.isDivider($0.text) }) else {
            return write(numbered, x: centerX, anchor: .middle, boldPosition: nil)
        }
        let filled = numbered.filter { !Self.trimmed($0.text).isEmpty && !Self.isDivider($0.text) }
        let title = filled.filter { $0.index < divider.index }
        let members = filled.filter { $0.index > divider.index }
        var markup = write(title, x: centerX, anchor: .middle, boldPosition: title.count - 1)
        markup.append(write(members, x: node.x + memberInset, anchor: .start, boldPosition: nil))
        return markup
    }

    /// The lines drawn across a node at the dividers of its label.
    func dividers(of node: NodeLayout, lineHeight: Float) -> SVGMarkup {
        let firstBaseline = firstBaseline(of: node, lineHeight: lineHeight)
        var markup = SVGMarkup()
        for (index, line) in node.label.lines.enumerated() where Self.isDivider(line) {
            let y = firstBaseline + Float(index) * lineHeight - fontSize * 0.35
            let start = LayoutPoint(x: node.x + 6.0, y: y)
            let end = LayoutPoint(x: node.x + node.width - 6.0, y: y)
            markup.append(
                """
                <line \(lineFrom: start, to: end) \
                stroke="\(attribute: node.style.stroke ?? dividerColor)" stroke-width="1.0"/>
                """
            )
        }
        return markup
    }

    /// The baseline of the first line of a label centred in `node`.
    private func firstBaseline(of node: NodeLayout, lineHeight: Float) -> Float {
        let totalHeight = Float(node.label.lines.count) * lineHeight
        return node.y + node.height / 2.0 - totalHeight / 2.0 + fontSize
    }
}

// MARK: - Text rules

extension SVGTextWriter {
    /// Whether a line of a label stands for a divider and not for text.
    static func isDivider(_ line: String) -> Bool {
        trimmed(line).elementsEqual("---".unicodeScalars)
    }

    /// `family` without quotes, blanks and empty entries; `sans-serif` when nothing
    /// is left.
    static func normalizedFontFamily(_ family: String) -> String {
        let names = family.unicodeScalars.split(separator: ",").map { part in
            var name = trimmed(part)
            name = trimming(name) { $0 == "'" }
            name = trimming(name) { $0 == "\"" }
            return String(String.UnicodeScalarView(name))
        }
        let joined = names.filter { !$0.isEmpty }.joined(separator: ",")
        return joined.isEmpty ? "sans-serif" : joined
    }

    private static func trimmed(_ text: String) -> Substring.UnicodeScalarView {
        trimmed(Substring(text).unicodeScalars)
    }

    /// `text` without the white space around it.
    private static func trimmed(_ text: Substring.UnicodeScalarView) -> Substring.UnicodeScalarView {
        trimming(text) { $0.properties.isWhitespace }
    }

    private static func trimming(
        _ text: Substring.UnicodeScalarView,
        while isRemoved: (Unicode.Scalar) -> Bool
    ) -> Substring.UnicodeScalarView {
        var rest = text.drop(while: isRemoved)
        while let last = rest.last, isRemoved(last) { rest.removeLast() }
        return rest
    }
}
