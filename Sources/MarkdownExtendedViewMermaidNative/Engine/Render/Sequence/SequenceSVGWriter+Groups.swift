// SequenceSVGWriter+Groups.swift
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

/// The boxes around participants and the frames around messages.
extension SequenceSVGWriter {
    /// A box behind a group of participants, tinted with the colour its author gave it.
    func box(_ box: SequenceBoxLayout) -> SVGMarkup {
        let frame = LayoutRect(x: box.x, y: box.y, width: box.width, height: box.height)
        var markup: SVGMarkup = """
            <rect \(rect: frame) \(fill: box.color ?? "none", opacity: 0.12) \
            \(stroke: theme.primaryBorderColor) stroke-width="1.2"/>
            """
        if let label = box.label {
            let start = LayoutPoint(
                x: box.x + theme.fontSize * 0.8, y: box.y + theme.fontSize * 0.9 + label.height / 2.0
            )
            markup.append(text.block(label, at: start, anchor: .start))
        }
        return markup
    }

    /// A frame such as `alt` with its sections. The keyword stands in a tab at the top
    /// left.
    func frame(_ frame: SequenceFrameLayout) -> SVGMarkup {
        let outline = LayoutRect(x: frame.x, y: frame.y, width: frame.width, height: frame.height)
        let border = theme.primaryBorderColor
        var markup: SVGMarkup = """
            <rect \(rect: outline) fill="none" \(stroke: border) stroke-width="2.0" stroke-dasharray="2 2"/>
            """
        for y in frame.dividers {
            if Task.isCancelled { break }
            let left = LayoutPoint(x: frame.x, y: y)
            let right = LayoutPoint(x: frame.x + frame.width, y: y)
            markup.append(
                "<line \(lineFrom: left, to: right) \(stroke: border) stroke-width=\"2.0\" stroke-dasharray=\"3 3\"/>"
            )
        }
        markup.append(
            """
            <polygon points="\(points: Self.tabCorners(frame.labelBox))" \(fill: theme.primaryColor) \
            \(stroke: border) stroke-width="1.1"/>
            """
        )
        for label in [frame.label] + frame.sectionLabels {
            if Task.isCancelled { break }
            markup.append(text.block(label.text, at: LayoutPoint(x: label.x, y: label.y)))
        }
        return markup
    }

    /// The corners of the tab in `box`, whose bottom right corner is cut off.
    private static func tabCorners(_ box: LayoutRect) -> [LayoutPoint] {
        let right = box.x + box.width
        let bottom = box.y + box.height
        return [
            LayoutPoint(x: box.x, y: box.y),
            LayoutPoint(x: right, y: box.y),
            LayoutPoint(x: right, y: box.y + box.height * 0.65),
            LayoutPoint(x: box.x + box.width * 0.8, y: bottom),
            LayoutPoint(x: box.x, y: bottom),
        ]
    }
}
