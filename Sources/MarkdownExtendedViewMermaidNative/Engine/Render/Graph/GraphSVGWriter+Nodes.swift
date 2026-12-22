// GraphSVGWriter+Nodes.swift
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

/// The nodes of a graph and the notes of a state diagram.
extension GraphSVGWriter {
    /// A node with its label and link. Nothing is written for a node that is hidden or
    /// stands for a subgraph.
    func node(_ node: NodeLayout) -> SVGMarkup {
        guard !node.hidden, node.anchorSubgraph == nil else { return SVGMarkup() }
        if kind == .er {
            return SVGElements.linked(node.link, SVGEntityBox(node, theme: theme, config: config).markup())
        }

        var markup = SVGNodeShapes.outline(of: node, theme: theme, config: config)
        let lineHeight = kind == .class ? config.classLabelLineHeight : config.labelLineHeight
        markup.append(text.dividers(of: node, lineHeight: theme.fontSize * lineHeight))
        if !Self.hidesLabel(node) {
            markup.append(label(of: node))
        }
        return SVGElements.linked(node.link, markup)
    }

    private func label(of node: NodeLayout) -> SVGMarkup {
        if node.label.lines.contains(where: SVGTextWriter.isDivider) {
            return text.nodeLabel(node, color: node.style.textColor)
        }
        let center = LayoutPoint(x: node.x + node.width / 2.0, y: node.y + node.height / 2.0)
        return text.block(node.label, at: center, size: labelFontSize, color: node.style.textColor)
    }

    /// Whether the label is blank, or the node is the start or the end of a state
    /// diagram, whose label is only a name.
    private static func hidesLabel(_ node: NodeLayout) -> Bool {
        SVGNodeShapes.isBlank(node.label) || SVGNodeShapes.isStart(node) || SVGNodeShapes.isEnd(node)
    }

    /// A sheet of paper with its top right corner folded.
    func stateNote(_ note: StateNoteLayout) -> SVGMarkup {
        let fold = Float.minimum(
            Float.maximum(theme.fontSize * 0.8, 8.0), Float.minimum(note.width, note.height) * 0.3
        )
        let (left, top) = (note.x, note.y)
        let (right, bottom) = (note.x + note.width, note.y + note.height)
        let (foldX, foldY) = (right - fold, top + fold)
        let foldPoints = [
            LayoutPoint(x: foldX, y: top), LayoutPoint(x: foldX, y: foldY), LayoutPoint(x: right, y: foldY),
        ]

        var markup: SVGMarkup = """
            <path d="M \(left, .two) \(top, .two) L \(foldX, .two) \(top, .two) \
            L \(right, .two) \(foldY, .two) L \(right, .two) \(bottom, .two) L \(left, .two) \(bottom, .two) Z" \
            \(fill: theme.sequenceNoteFill) \(stroke: theme.sequenceNoteBorder) stroke-width="1.1"/>\
            <polyline points="\(points: foldPoints)" fill="none" \(stroke: theme.sequenceNoteBorder) \
            stroke-width="1.0"/>
            """
        let center = LayoutPoint(x: note.x + note.width / 2.0, y: note.y + note.height / 2.0)
        markup.append(text.block(note.label, at: center, size: labelFontSize))
        return markup
    }
}
