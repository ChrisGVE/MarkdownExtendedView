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

/// Which part of a line its `y` coordinate gives.
enum SVGTextBaseline: Sendable {
    /// The line that letters stand on.
    case alphabetic
    /// Half the height of a lower-case letter above it, as `dominant-baseline` with
    /// the value `middle`.
    case middle
}

/// The weights that diagrams use beside the normal one. Both are drawn in bold.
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

/// Writes the text of one diagram.
///
/// Every line is a `<text>` element of its own with its final position. The view that
/// shows the diagrams does not draw `<tspan>` elements and does not know the
/// attributes `dy` and `dominant-baseline`.
///
/// The functions that write many lines stop early when the task is cancelled.
struct SVGTextWriter {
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
    /// theme. A line that stands for a divider stays empty.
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
        let lineHeight = size * lineHeightFactor
        let totalHeight = Float(label.lines.count) * size * lineHeightFactor
        let baseline = onBaseline ? position.y : position.y - totalHeight / 2.0 + size

        var markup = SVGMarkup()
        for (index, text) in label.lines.enumerated() where !Self.isDivider(text) {
            if Task.isCancelled { break }
            let start = LayoutPoint(x: position.x, y: baseline + Float(index) * lineHeight)
            markup.append(
                line(text, at: start, anchor: anchor, size: size, color: color ?? defaultColor, weight: weight)
            )
        }
        return markup
    }

    /// One line of text. Nothing is written for a blank one.
    func line(
        _ text: String,
        at position: LayoutPoint,
        anchor: SVGTextAnchor,
        size: Float? = nil,
        color: String,
        weight: SVGFontWeight? = nil,
        baseline: SVGTextBaseline = .alphabetic
    ) -> SVGMarkup {
        guard !FloatText.trimmed(text[...]).isEmpty else { return SVGMarkup() }
        let size = size ?? fontSize
        let y = baseline == .middle ? position.y + size * SVGTypeface.halfLetterHeight : position.y
        let family = weight == nil ? SVGTypeface.regular : SVGTypeface.bold

        var markup: SVGMarkup = """
            <text x="\(position.x, .two)" y="\(y, .two)" text-anchor="\(anchor.keyword)" \
            font-family="\(family)" font-size="\(size)" \(fill: color)
            """
        if let weight {
            markup.append(" font-weight=\"\(weight.keyword)\"")
        }
        markup.append(">\(text: text)</text>")
        return markup
    }

    /// A part of a line with a weight of its own.
    struct Run {
        let text: String
        var weight: SVGFontWeight?
    }

    /// One line made of parts that follow each other without a gap.
    ///
    /// `width` measures a part, with the spaces at its ends. The parts are placed by
    /// these widths, so it should measure the fonts of `SVGTypeface`.
    func line(
        _ runs: [Run],
        at position: LayoutPoint,
        anchor: SVGTextAnchor,
        size: Float? = nil,
        color: String,
        width: (Run) throws -> Float
    ) rethrows -> SVGMarkup {
        let widths = try runs.map(width)
        let total = widths.reduce(0, +)
        var x = position.x
        switch anchor {
        case .start: break
        case .middle: x -= total / 2.0
        case .end: x -= total
        }
        var markup = SVGMarkup()
        for (run, advance) in zip(runs, widths) {
            // A viewer drops the spaces at the start of an element, so each part is
            // placed by its first letter.
            let spaces = String(run.text.prefix { $0.isWhitespace })
            let indent = spaces.isEmpty ? 0 : try width(Run(text: spaces, weight: run.weight))
            markup.append(
                line(
                    run.text, at: LayoutPoint(x: x + indent, y: position.y), anchor: .start,
                    size: size, color: color, weight: run.weight
                )
            )
            x += advance
        }
        return markup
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
        var markup = SVGMarkup()
        for (position, line) in lines.enumerated() {
            if Task.isCancelled { break }
            markup.append(
                self.line(
                    line.text, at: LayoutPoint(x: x, y: firstBaseline + Float(line.index) * lineHeight),
                    anchor: anchor, color: color, weight: position == boldPosition ? .semibold : nil
                )
            )
        }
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
        let filled = numbered.filter { !FloatText.trimmed($0.text[...]).isEmpty && !Self.isDivider($0.text) }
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
            if Task.isCancelled { break }
            let y = firstBaseline + Float(index) * lineHeight - fontSize * 0.35
            let start = LayoutPoint(x: node.x + 6.0, y: y)
            let end = LayoutPoint(x: node.x + node.width - 6.0, y: y)
            markup.append(
                "<line \(lineFrom: start, to: end) \(stroke: node.style.stroke ?? dividerColor) stroke-width=\"1.0\"/>"
            )
        }
        return markup
    }

    /// The baseline of the first line of a label centred in `node`.
    private func firstBaseline(of node: NodeLayout, lineHeight: Float) -> Float {
        let totalHeight = Float(node.label.lines.count) * lineHeight
        return node.y + node.height / 2.0 - totalHeight / 2.0 + fontSize
    }

    /// Whether a line of a label stands for a divider and not for text.
    static func isDivider(_ line: String) -> Bool {
        FloatText.trimmed(line[...]) == "---"
    }
}
