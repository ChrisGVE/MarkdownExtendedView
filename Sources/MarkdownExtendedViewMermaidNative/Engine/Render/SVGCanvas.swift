// SVGCanvas.swift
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

/// The size of a document and the part of the drawing plane it shows.
struct SVGCanvas: Equatable {
    /// A width and a height in user units.
    struct Size: Equatable {
        var width: Float
        var height: Float
    }

    var size: Size
    var viewBox: LayoutRect
}

extension SVGCanvas {
    /// The canvas on which `layout` is drawn.
    init(layout: Layout, config: LayoutConfig) {
        let width = Float.maximum(layout.width, 1.0)
        let height = Float.maximum(layout.height, 1.0)
        switch layout.diagram {
        case let .error(error):
            size = Size(width: error.renderWidth, height: error.renderHeight)
            viewBox = LayoutRect(x: 0.0, y: 0.0, width: error.viewboxWidth, height: error.viewboxHeight)
        case let .gitGraph(graph):
            size = Size(width: width, height: height)
            viewBox = LayoutRect(x: -graph.offsetX, y: -graph.offsetY, width: graph.width, height: graph.height)
        case _ where layout.kind == .mindmap:
            self = Self.around(layout.nodes.values, padding: config.mindmap.padding)
        case .sequence:
            self = Self.sequence(width: layout.width, height: layout.height)
        default:
            size = Size(width: width, height: height)
            viewBox = LayoutRect(x: 0.0, y: 0.0, width: width, height: height)
        }
    }

    /// The canvas that holds `nodes` with `padding` on every side.
    private static func around(_ nodes: [NodeLayout], padding: Float) -> SVGCanvas {
        let largest = Float.greatestFiniteMagnitude
        var (minX, minY, maxX, maxY) = (largest, largest, -largest, -largest)
        for node in nodes {
            minX = Float.minimum(minX, node.x)
            minY = Float.minimum(minY, node.y)
            maxX = Float.maximum(maxX, node.x + node.width)
            maxY = Float.maximum(maxY, node.y + node.height)
        }
        if minX == largest { (minX, maxX) = (0.0, 1.0) }
        if minY == largest { (minY, maxY) = (0.0, 1.0) }
        let width = Float.maximum(maxX - minX + padding * 2.0, 1.0)
        let height = Float.maximum(maxY - minY + padding * 2.0, 1.0)
        return SVGCanvas(
            size: Size(width: width, height: height),
            viewBox: LayoutRect(x: minX - padding, y: minY - padding, width: width, height: height)
        )
    }

    /// The canvas of a sequence diagram, which needs a margin around its layout.
    private static func sequence(width: Float, height: Float) -> SVGCanvas {
        let (left, right, top, bottom): (Float, Float, Float, Float) = (50.0, 50.0, 10.0, 11.0)
        let width = Float.maximum(width + left + right, 1.0)
        let height = Float.maximum(height + top + bottom, 1.0)
        return SVGCanvas(
            size: Size(width: width, height: height),
            viewBox: LayoutRect(x: -left, y: -top, width: width, height: height)
        )
    }
}

extension SVGCanvas.Size {
    /// The size extended on one side until width divided by height is `ratio`.
    ///
    /// Neither side is ever below 1. A ratio that is not a positive finite number
    /// is ignored.
    func extended(toRatio ratio: Float?) -> SVGCanvas.Size {
        var width = Float.maximum(width, 1.0)
        var height = Float.maximum(height, 1.0)
        let current = width / height
        if let ratio, ratio.isFinite, ratio > 0.0, abs(current - ratio) >= 1e-6 {
            if current < ratio {
                width = height * ratio
            } else {
                height = width / ratio
            }
        }
        return SVGCanvas.Size(width: Float.maximum(width, 1.0), height: Float.maximum(height, 1.0))
    }
}
