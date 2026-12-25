// SequenceSVGWriter+Participants.swift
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

/// The participants, and what stands on their lifelines.
extension SequenceSVGWriter {
    /// A participant at the top of the diagram or repeated at the bottom.
    ///
    /// Every type of participant is a box, an actor too.
    func participant(_ node: NodeLayout) -> SVGMarkup {
        let frame = LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height)
        var markup: SVGMarkup = """
            <rect \(rect: frame) rx="3" ry="3" \(fill: theme.sequenceActorFill) \
            \(stroke: theme.sequenceActorBorder) stroke-width="1.0"/>
            """
        // Names that start like the generated names of a state diagram stay hidden.
        if !SVGNodeShapes.isBlank(node.label), !SVGNodeShapes.isStart(node), !SVGNodeShapes.isEnd(node) {
            let center = LayoutPoint(x: node.x + node.width / 2.0, y: node.y + node.height / 2.0)
            markup.append(text.block(node.label, at: center, color: node.style.textColor))
        }
        return SVGElements.linked(node.link, markup)
    }

    func lifeline(_ lifeline: Lifeline) -> SVGMarkup {
        let top = LayoutPoint(x: lifeline.x, y: lifeline.y1)
        let bottom = LayoutPoint(x: lifeline.x, y: lifeline.y2)
        return "<line \(lineFrom: top, to: bottom) \(stroke: theme.sequenceActorLine) stroke-width=\"0.5\"/>"
    }

    /// The bar that shows for how long a participant is active.
    func activation(_ bar: SequenceActivationLayout) -> SVGMarkup {
        let frame = LayoutRect(x: bar.x, y: bar.y, width: bar.width, height: bar.height)
        return """
            <rect \(rect: frame) \(fill: theme.sequenceActivationFill) \
            \(stroke: theme.sequenceActivationBorder) stroke-width="1"/>
            """
    }

    /// A note looks like the one of a state diagram, apart from the size of its text.
    func note(_ note: SequenceNoteLayout) -> SVGMarkup {
        // Only the frame and the label of a state note are drawn.
        graph.stateNote(
            StateNoteLayout(
                x: note.x, y: note.y, width: note.width, height: note.height, label: note.label,
                position: .rightOf, target: ""
            )
        )
    }
}
