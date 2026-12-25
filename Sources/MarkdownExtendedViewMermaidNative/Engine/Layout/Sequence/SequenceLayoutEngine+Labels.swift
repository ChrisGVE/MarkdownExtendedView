// SequenceLayoutEngine+Labels.swift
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

/// Puts the labels of messages where they cover as little as possible.
extension SequenceLayoutEngine {

    /// Set the anchor of every label of a message in `layout`.
    static func resolveSequenceLabelPositions(in layout: inout Layout, theme: Theme) throws {
        guard case let .sequence(data) = layout.diagram, !layout.edges.isEmpty else { return }
        var search = SequenceLabelSearch(
            paths: layout.edges.map(\.points),
            occupied: obstacles(nodes: layout.nodes, data: data, fontSize: theme.fontSize),
            fontSize: theme.fontSize
        )
        for index in layout.edges.indices {
            try Task.checkCancellation()
            let edge = layout.edges[index]
            if let label = edge.label {
                let anchor = search.centerAnchor(for: label, at: index)
                layout.edges[index].labelAnchor = anchor
                search.occupy(SequenceLabelPlace.center.area(of: label, at: anchor))
            }
            if let label = edge.startLabel {
                let anchor = search.endpointAnchor(for: label, atStart: true, at: index)
                layout.edges[index].startLabelAnchor = anchor
                if let anchor {
                    search.occupy(SequenceLabelPlace.endpoint.area(of: label, at: anchor))
                }
            }
            if let label = edge.endLabel {
                let anchor = search.endpointAnchor(for: label, atStart: false, at: index)
                layout.edges[index].endLabelAnchor = anchor
                if let anchor {
                    search.occupy(SequenceLabelPlace.endpoint.area(of: label, at: anchor))
                }
            }
        }
    }

    /// Everything a label should not cover, besides messages and other labels.
    private static func obstacles(
        nodes: SortedMap<String, NodeLayout>, data: SequenceData, fontSize: Float
    ) -> [LayoutRect] {
        var rects = nodes.values.map(area(of:))
        rects += data.lifelines.map {
            LayoutRect(x: $0.x - 1.5, y: $0.y1, width: 3, height: Float.maximum($0.y2 - $0.y1, 0))
        }
        rects += data.footboxes.map(area(of:))
        for frame in data.frames { rects += obstacles(in: frame, fontSize: fontSize) }
        rects += data.notes.map {
            LayoutRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height)
        }
        rects += data.activations.map {
            LayoutRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height)
        }
        let radius = Float.maximum(fontSize * 0.45, 6)
        rects += data.numbers.map {
            LayoutRect(x: $0.x - radius, y: $0.y - radius, width: radius * 2, height: radius * 2)
        }
        return rects
    }

    private static func area(of node: NodeLayout) -> LayoutRect {
        LayoutRect(x: node.x, y: node.y, width: node.width, height: node.height)
    }

    /// The tab, the four sides, the conditions and the dividers of a frame. A label may
    /// stand inside a frame.
    private static func obstacles(
        in frame: SequenceFrameLayout, fontSize: Float
    ) -> [LayoutRect] {
        let pad: Float = 1.5
        let left = frame.x - pad
        let top = frame.y - pad
        let width = frame.width + pad * 2
        let height = frame.height + pad * 2
        var rects = [
            frame.labelBox,
            LayoutRect(x: left, y: top, width: width, height: pad * 2),
            LayoutRect(x: left, y: frame.y + frame.height - pad, width: width, height: pad * 2),
            LayoutRect(x: left, y: top, width: pad * 2, height: height),
            LayoutRect(x: frame.x + frame.width - pad, y: top, width: pad * 2, height: height),
        ]
        let padX = Float.maximum(fontSize * 0.18, 1.5)
        let padY = Float.maximum(fontSize * 0.15, 1.2)
        rects += frame.sectionLabels.map { label in
            LayoutRect(
                x: label.x - label.text.width / 2 - padX,
                y: label.y - label.text.height / 2 - padY,
                width: label.text.width + padX * 2, height: label.text.height + padY * 2
            )
        }
        rects += frame.dividers.map {
            LayoutRect(x: frame.x, y: $0 - pad, width: frame.width, height: pad * 2)
        }
        return rects
    }
}
