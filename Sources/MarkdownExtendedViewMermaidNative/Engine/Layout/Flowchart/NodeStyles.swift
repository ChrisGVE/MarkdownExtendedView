// NodeStyles.swift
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

/// Combines the style statements of a source into one style per node and edge.
enum NodeStyles {

    /// The style of a node: its classes in the order they were given, then its own.
    static func resolveNodeStyle(_ nodeId: String, graph: Graph) -> NodeStyle {
        var style = NodeStyle()
        for className in graph.nodeClasses[nodeId] ?? [] {
            if let classStyle = graph.classDefs[className] {
                mergeNodeStyle(classStyle, into: &style)
            }
        }
        if let nodeStyle = graph.nodeStyles[nodeId] {
            mergeNodeStyle(nodeStyle, into: &style)
        }
        return style
    }

    /// The style of the edge at `index`: the default, then its own.
    static func resolveEdgeStyle(_ index: Int, graph: Graph) -> EdgeStyleOverride {
        var style = graph.edgeStyleDefault ?? EdgeStyleOverride()
        if let edgeStyle = graph.edgeStyles[index] {
            mergeEdgeStyle(edgeStyle, into: &style)
        }
        return style
    }

    /// Replace the properties of `target` that `source` sets.
    static func mergeNodeStyle(_ source: NodeStyle, into target: inout NodeStyle) {
        target.fill = source.fill ?? target.fill
        target.stroke = source.stroke ?? target.stroke
        target.textColor = source.textColor ?? target.textColor
        target.strokeWidth = source.strokeWidth.flatMap(sanitizeStrokeWidth) ?? target.strokeWidth
        target.strokeDasharray = source.strokeDasharray ?? target.strokeDasharray
        target.lineColor = source.lineColor ?? target.lineColor
    }

    /// Replace the properties of `target` that `source` sets.
    static func mergeEdgeStyle(_ source: EdgeStyleOverride, into target: inout EdgeStyleOverride) {
        target.stroke = source.stroke ?? target.stroke
        target.strokeWidth = source.strokeWidth.flatMap(sanitizeStrokeWidth) ?? target.strokeWidth
        target.dasharray = source.dasharray ?? target.dasharray
        target.labelColor = source.labelColor ?? target.labelColor
    }

    /// A width that can be drawn: negative ones become 0, others than finite none.
    static func sanitizeStrokeWidth(_ width: Float) -> Float? {
        width.isFinite ? Float.maximum(width, 0) : nil
    }
}
