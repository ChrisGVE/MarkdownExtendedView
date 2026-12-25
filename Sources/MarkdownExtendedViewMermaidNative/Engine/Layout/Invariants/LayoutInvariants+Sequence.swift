// LayoutInvariants+Sequence.swift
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

extension LayoutInvariants {

    /// Check the parts that only a sequence diagram has.
    static func checkSequence(
        _ data: SequenceData, of layout: Layout, _ report: inout InvariantReport
    ) throws {
        for line in data.lifelines {
            report.checkFinite(line.x, at: "lifelines[\(line.id)].x")
            report.checkFinite(line.y1, at: "lifelines[\(line.id)].y1")
            report.checkFinite(line.y2, at: "lifelines[\(line.id)].y2")
        }
        checkParticipantBoxes(data, &report)
        try checkFrames(data.frames, &report)
        for (index, note) in data.notes.enumerated() {
            let path = "sequence.notes[\(index)]"
            report.checkRect(
                LayoutRect(x: note.x, y: note.y, width: note.width, height: note.height), at: path
            )
            report.checkTextBlock(note.label, at: "\(path).label")
        }
        for (index, bar) in data.activations.enumerated() {
            report.checkRect(
                LayoutRect(x: bar.x, y: bar.y, width: bar.width, height: bar.height),
                at: "sequence.activations[\(index):\(bar.participant)]"
            )
        }
        for (index, number) in data.numbers.enumerated() {
            report.checkPoint(
                LayoutPoint(x: number.x, y: number.y), at: "sequence.numbers[\(index)]"
            )
        }
        try checkLabelsAndLifelines(data, of: layout, &report)
    }

    private static func checkParticipantBoxes(
        _ data: SequenceData, _ report: inout InvariantReport
    ) {
        for (index, box) in data.footboxes.enumerated() {
            let path = "sequence.footboxes[\(index):\(box.id)]"
            report.checkRect(
                LayoutRect(x: box.x, y: box.y, width: box.width, height: box.height), at: path
            )
            report.checkTextBlock(box.label, at: "\(path).label")
        }
        for (index, box) in data.boxes.enumerated() {
            let path = "sequence.boxes[\(index)]"
            report.checkRect(
                LayoutRect(x: box.x, y: box.y, width: box.width, height: box.height), at: path
            )
            if let label = box.label { report.checkTextBlock(label, at: "\(path).label") }
        }
    }

    private static func checkFrames(
        _ frames: [SequenceFrameLayout], _ report: inout InvariantReport
    ) throws {
        for (index, frame) in frames.enumerated() {
            try Task.checkCancellation()
            let path = "sequence.frames[\(index)]"
            report.checkRect(
                LayoutRect(x: frame.x, y: frame.y, width: frame.width, height: frame.height),
                at: path
            )
            report.checkRect(frame.labelBox, at: "\(path).label_box")
            checkSequenceLabel(frame.label, at: "\(path).label", &report)
            for (section, label) in frame.sectionLabels.enumerated() {
                checkSequenceLabel(label, at: "\(path).section_labels[\(section)]", &report)
            }
            for (divider, y) in frame.dividers.enumerated() {
                report.checkFinite(y, at: "\(path).dividers[\(divider)]")
            }
        }
    }

    private static func checkSequenceLabel(
        _ label: SequenceLabel, at path: String, _ report: inout InvariantReport
    ) {
        report.checkPoint(LayoutPoint(x: label.x, y: label.y), at: path)
        report.checkTextBlock(label.text, at: "\(path).text")
    }

    /// Check that the label of a message covers no lifeline but those that it connects.
    private static func checkLabelsAndLifelines(
        _ data: SequenceData, of layout: Layout, _ report: inout InvariantReport
    ) throws {
        for (index, edge) in layout.edges.enumerated() {
            try Task.checkCancellation()
            guard let label = edge.label, let anchor = edge.labelAnchor else { continue }
            let area = centeredTextRect(anchor, label, pad: 4)
            for line in data.lifelines {
                let lineArea = LayoutRect(
                    x: line.x - 1.5, y: line.y1, width: 3, height: line.y2 - line.y1
                )
                if rectsOverlap(area, lineArea), line.id != edge.from, line.id != edge.to {
                    report.add(
                        "sequence label overlaps lifeline '\(line.id)'",
                        at: "\(edgePath(edge, index: index)).label"
                    )
                }
            }
        }
    }
}
