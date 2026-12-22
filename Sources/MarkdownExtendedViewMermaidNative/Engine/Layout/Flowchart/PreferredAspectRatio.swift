// PreferredAspectRatio.swift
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

/// Spreads a finished layout out towards a wanted width-to-height ratio.
enum PreferredAspectRatio {

    /// Move the parts of `layout` apart until it has the ratio that `config` asks for.
    ///
    /// Only positions grow, not the nodes, so several passes are needed to come close
    /// to the ratio. Kinds other than node-and-edge diagrams are left as they are.
    static func applyPreferredAspectRatioLayout(_ layout: inout Layout, config: LayoutConfig) {
        guard let target = config.preferredAspectRatio, target.isFinite, target > 0,
            case .graph = layout.diagram
        else { return }

        var totalX: Float = 1
        var totalY: Float = 1
        for _ in 0..<LayoutConstants.preferredAspectMaxPasses {
            let size = graphLayoutDimensions(layout)
            let current = size.width / size.height
            if abs(current - target) <= LayoutConstants.preferredAspectTolerance { break }

            var scaleX: Float = 1
            var scaleY: Float = 1
            if current < target {
                scaleX = Float.minimum(target / current, remainingExpansion(after: totalX))
            } else {
                scaleY = Float.minimum(current / target, remainingExpansion(after: totalY))
            }
            if abs(scaleX - 1) <= 1e-3, abs(scaleY - 1) <= 1e-3 { break }

            scaleGraphGeometry(&layout, x: scaleX, y: scaleY)
            totalX *= scaleX
            totalY *= scaleY
        }

        let size = graphLayoutDimensions(layout)
        layout.width = size.width
        layout.height = size.height
    }

    /// How much further an axis may grow when it has grown by `total` already.
    private static func remainingExpansion(after total: Float) -> Float {
        Float.maximum(LayoutConstants.preferredAspectMaxExpansion / total, 1)
    }

    /// Scale every position, and the size of the subgraphs.
    private static func scaleGraphGeometry(_ layout: inout Layout, x: Float, y: Float) {
        func scale(_ point: inout LayoutPoint) {
            point.x *= x
            point.y *= y
        }
        func scale(_ point: inout LayoutPoint?) {
            point?.x *= x
            point?.y *= y
        }

        layout.nodes.updateValues { _, node in
            node.x *= x
            node.y *= y
        }
        for index in layout.edges.indices {
            for point in layout.edges[index].points.indices {
                scale(&layout.edges[index].points[point])
            }
            scale(&layout.edges[index].labelAnchor)
            scale(&layout.edges[index].startLabelAnchor)
            scale(&layout.edges[index].endLabelAnchor)
        }
        for index in layout.subgraphs.indices {
            layout.subgraphs[index].x *= x
            layout.subgraphs[index].y *= y
            layout.subgraphs[index].width *= x
            layout.subgraphs[index].height *= y
        }
        if case var .graph(notes) = layout.diagram {
            for index in notes.indices {
                notes[index].x *= x
                notes[index].y *= y
            }
            layout.diagram = .graph(stateNotes: notes)
        }
    }

    /// The size of the picture that shows the whole layout with its margin.
    private static func graphLayoutDimensions(_ layout: Layout) -> (width: Float, height: Float) {
        var (maxX, maxY) = LayoutBounds.boundsWithEdges(
            nodes: layout.nodes, subgraphs: layout.subgraphs, edges: layout.edges
        )
        if case let .graph(notes) = layout.diagram {
            for note in notes {
                maxX = Float.maximum(maxX, note.x + note.width)
                maxY = Float.maximum(maxY, note.y + note.height)
            }
        }
        return (
            Float.maximum(maxX + LayoutConstants.layoutBoundaryPad, 1),
            Float.maximum(maxY + LayoutConstants.layoutBoundaryPad, 1)
        )
    }
}
