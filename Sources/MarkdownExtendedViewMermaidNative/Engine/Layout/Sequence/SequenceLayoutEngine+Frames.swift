// SequenceLayoutEngine+Frames.swift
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

extension SequenceLayoutEngine {

    /// The frames around messages, outer ones before those inside them.
    ///
    /// A frame without a message has no place and is left out.
    static func placeFrames(
        _ input: Input, nodes: SortedMap<String, NodeLayout>, ends: [MessageEnds],
        rows: MessageRows
    ) throws -> [SequenceFrameLayout] {
        let frames = input.graph.sequenceFrames.enumerated().sorted { a, b in
            if a.element.startIdx != b.element.startIdx {
                return a.element.startIdx < b.element.startIdx
            }
            if a.element.endIdx != b.element.endIdx {
                return a.element.endIdx > b.element.endIdx
            }
            return a.offset < b.offset
        }
        var placed: [SequenceFrameLayout] = []
        for (_, frame) in frames {
            try Task.checkCancellation()
            guard let first = rows.messageY(frame.startIdx), frame.startIdx < frame.endIdx,
                let span = centerSpan(of: frame, ends: ends, nodes: nodes)
            else { continue }
            let box = frameBox(of: frame, span: span, firstY: first, rows: rows, input)
            let dividers = zip(frame.sections, frame.sections.dropFirst()).map { section, _ in
                (rows.messageY(max(section.endIdx, 1) - 1) ?? first) + input.theme.fontSize * 0.9
            }
            placed.append(try label(frame, in: box, dividers: dividers, input))
        }
        return placed
    }

    /// The outermost lifelines that the messages in `frame` touch.
    private static func centerSpan(
        of frame: SequenceFrame, ends: [MessageEnds], nodes: SortedMap<String, NodeLayout>
    ) -> (min: Float, max: Float)? {
        var span = (min: Float.infinity, max: -Float.infinity)
        func include(_ center: Float) {
            span.min = Float.minimum(span.min, center)
            span.max = Float.maximum(span.max, center)
        }
        for message in ends[frame.startIdx..<min(frame.endIdx, ends.count)] {
            include(message.from)
            include(message.to)
        }
        if !span.min.isFinite || !span.max.isFinite {
            for node in nodes.values { include(laneCenter(node)) }
        }
        return span.min.isFinite && span.max.isFinite ? span : nil
    }

    /// The outline of a frame: around its messages, and the notes between them.
    private static func frameBox(
        of frame: SequenceFrame, span: (min: Float, max: Float), firstY: Float,
        rows: MessageRows, _ input: Input
    ) -> LayoutRect {
        let font = input.theme.fontSize
        var minY = firstY
        var maxY = rows.messageY(frame.endIdx - 1) ?? firstY
        for note in rows.notes where note.index >= frame.startIdx && note.index <= frame.endIdx {
            minY = Float.minimum(minY, note.y)
            maxY = Float.maximum(maxY, note.y + note.height)
        }
        let padX = Float.maximum(font * 0.7, 11)
        let above = Float.maximum(input.metrics.baseSpacing * 1.8, font * 3.9)
        let below = Float.maximum(font * 0.85, 12)
        return LayoutRect(
            x: span.min - padX, y: minY - above,
            width: (span.max - span.min) + padX + font * 1.05,
            height: Float.maximum(maxY - minY, 0) + above + below
        )
    }

    // MARK: Labels

    /// Add the tab with the keyword, and the condition of every section.
    private static func label(
        _ frame: SequenceFrame, in box: LayoutRect, dividers: [Float], _ input: Input
    ) throws -> SequenceFrameLayout {
        let font = input.theme.fontSize
        let keyword = input.measure(keyword(of: frame.kind))
        let tab = LayoutRect(
            x: box.x, y: box.y,
            width: Float.maximum(keyword.width + font * 1.2, font * 3.1),
            height: Float.maximum(font * 1.25, 20)
        )
        var sectionLabels: [SequenceLabel] = []
        for (index, section) in frame.sections.enumerated() {
            try Task.checkCancellation()
            guard let label = section.label else { continue }
            let text = input.measure("[\(label)]")
            sectionLabels.append(SequenceLabel(
                x: sectionLabelX(text, isFirst: index == 0, box: box, tab: tab, font: font),
                y: index == 0
                    ? box.y + tab.height - font * 0.15 : dividers[index - 1] + font * 0.9,
                text: text
            ))
        }
        return SequenceFrameLayout(
            kind: frame.kind, x: box.x, y: box.y, width: box.width, height: box.height,
            labelBox: tab,
            label: SequenceLabel(
                x: tab.x + tab.width / 2, y: tab.y + tab.height / 2, text: keyword
            ),
            sectionLabels: sectionLabels, dividers: dividers
        )
    }

    /// The first condition stands to the right of the tab, the others in the middle. A
    /// condition wider than the frame reaches past it on both sides.
    private static func sectionLabelX(
        _ text: TextBlock, isFirst: Bool, box: LayoutRect, tab: LayoutRect, font: Float
    ) -> Float {
        let half = text.width / 2
        let pad = font * (isFirst ? 0.4 : 0.45)
        let preferred = isFirst
            ? box.x + tab.width + font * 3 + half : box.x + box.width / 2
        let minX = box.x + half + pad
        let maxX = box.x + box.width - half - pad
        return minX <= maxX
            ? LabelPlacement.clamp(preferred, minX, maxX) : (minX + maxX) / 2
    }

    private static func keyword(of kind: SequenceFrameKind) -> String {
        switch kind {
        case .alt: return "alt"
        case .opt: return "opt"
        case .loop: return "loop"
        case .par: return "par"
        case .rect: return "rect"
        case .critical: return "critical"
        case .break: return "break"
        }
    }
}
