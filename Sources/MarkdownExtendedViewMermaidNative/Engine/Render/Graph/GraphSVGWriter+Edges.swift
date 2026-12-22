// GraphSVGWriter+Edges.swift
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

/// The lines between nodes with the marks at their ends.
extension GraphSVGWriter {
    /// How the line of an edge is drawn.
    private struct EdgeLine {
        let color: String
        let width: Float
        let dashes: String?
    }

    /// The edge at `index` with its marks and labels.
    func edge(_ edge: EdgeLayout, index: Int, nodes: SortedMap<String, NodeLayout>) -> SVGMarkup {
        let line = line(of: edge)
        var markup: SVGMarkup = """
            <path id="\(edgeID: index)" class="edgePath" data-edge-id="\(edgeID: index)" \
            d="\(SVGPathData.polyline(edge.points))" fill="none" \(stroke: line.color) \
            stroke-width="\(line.width)"\(dashPattern: line.dashes) \
            stroke-linecap="round" stroke-linejoin="round"/>
            """
        markup.append(kind == .flowchart ? arrowheads(of: edge, line, nodes: nodes) : markers(of: edge, line))
        markup.append(decorations(of: edge, line))
        markup.append(labels(of: edge, index: index))
        return markup
    }

    private func line(of edge: EdgeLayout) -> EdgeLine {
        let base: Float = kind == .flowchart ? 2.0 : 1.0
        let width: Float = edge.style == .thick ? 3.5 : base
        return EdgeLine(
            color: edge.overrideStyle.stroke ?? theme.lineColor,
            width: SVGNodeShapes.strokeWidth(edge.overrideStyle.strokeWidth, default: width),
            dashes: edge.overrideStyle.dasharray ?? (edge.style == .dotted ? "4 4" : nil)
        )
    }

    // MARK: - Marks

    /// The arrowheads of every kind but flowcharts.
    private func markers(of edge: EdgeLayout, _ line: EdgeLine) -> SVGMarkup {
        var markup = SVGMarkup()
        if edge.arrowStart {
            let shape = marker(for: edge.arrowStartKind, atStart: true)
            markup.append(SVGMarkers.marker(shape, on: edge.points, atStart: true, color: line.color))
        }
        if edge.arrowEnd {
            let shape = marker(for: edge.arrowEndKind, atStart: false)
            markup.append(SVGMarkers.marker(shape, on: edge.points, atStart: false, color: line.color))
        }
        return markup
    }

    private func marker(for arrowhead: EdgeArrowhead?, atStart: Bool) -> SVGMarkerShape {
        if kind == .state { return .transition }
        switch kind == .class ? arrowhead : nil {
        case .openTriangle: return atStart ? .openTriangleStart : .openTriangleEnd
        case .classDependency: return atStart ? .dependencyStart : .dependencyEnd
        case nil: return atStart ? .arrowStart : .arrowEnd
        }
    }

    /// The arrowheads of a flowchart. They point straight into the side of the node
    /// where the edge ends, whatever direction the edge comes from.
    private func arrowheads(
        of edge: EdgeLayout, _ line: EdgeLine, nodes: SortedMap<String, NodeLayout>
    ) -> SVGMarkup {
        var markup = SVGMarkup()
        if edge.arrowStart, let tip = edge.points.first {
            let angle = nodes[edge.from].flatMap { Self.flowchartEndpointArrowAngle(at: tip, of: $0) }
                ?? SVGEdgeMarks.angle(along: edge.points, atStart: true) + 180.0
            markup.append(SVGEdgeMarks.arrowhead(at: tip, angle: angle, color: line.color, strokeWidth: line.width))
        }
        if edge.arrowEnd, let tip = edge.points.last {
            let angle = nodes[edge.to].flatMap { Self.flowchartEndpointArrowAngle(at: tip, of: $0) }
                ?? SVGEdgeMarks.angle(along: edge.points, atStart: false)
            markup.append(SVGEdgeMarks.arrowhead(at: tip, angle: angle, color: line.color, strokeWidth: line.width))
        }
        return markup
    }

    /// The direction, in degrees, that points from the side of `node` nearest to
    /// `point` into the node. No direction when the point is not close to a side.
    static func flowchartEndpointArrowAngle(at point: LayoutPoint, of node: NodeLayout) -> Float? {
        guard !node.hidden else { return nil }
        var nearest: (distance: Float, angle: Float) = (abs(point.x - node.x), 0.0)
        let others: [(distance: Float, angle: Float)] = [
            (abs(point.x - (node.x + node.width)), 180.0),
            (abs(point.y - node.y), 90.0),
            (abs(point.y - (node.y + node.height)), -90.0),
        ]
        for side in others where nearest.distance > side.distance {
            nearest = side
        }
        let tolerance = Float.maximum(Float.maximum(node.width, node.height), 1.0) * 0.25
        return nearest.distance <= tolerance ? nearest.angle : nil
    }

    private func decorations(of edge: EdgeLayout, _ line: EdgeLine) -> SVGMarkup {
        var markup = SVGMarkup()
        func append(_ decoration: EdgeDecoration?, at point: LayoutPoint?, atStart: Bool) {
            guard let decoration, let point else { return }
            let angle = SVGEdgeMarks.angle(along: edge.points, atStart: atStart)
            markup.append(
                SVGEdgeMarks.decoration(
                    decoration, at: point, angle: angle, color: line.color, strokeWidth: line.width, atStart: atStart
                )
            )
        }
        append(edge.startDecoration, at: edge.points.first, atStart: true)
        append(edge.endDecoration, at: edge.points.last, atStart: false)
        return markup
    }
}
