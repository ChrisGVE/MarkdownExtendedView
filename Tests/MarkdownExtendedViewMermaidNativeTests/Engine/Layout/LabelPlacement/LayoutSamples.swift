// LayoutSamples.swift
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

@testable import MarkdownExtendedViewMermaidNative

extension TextBlock {
    /// A label of which only the size matters.
    static func sized(_ width: Float, _ height: Float) -> TextBlock {
        TextBlock(lines: ["x"], width: width, height: height)
    }
}

extension EdgeLayout {
    /// An edge of which only the ends, the path and the labels matter.
    static func plain(
        from: String = "A", to: String = "B", points: [LayoutPoint], label: TextBlock? = nil,
        startLabel: TextBlock? = nil, endLabel: TextBlock? = nil
    ) -> EdgeLayout {
        EdgeLayout(
            from: from, to: to, label: label, startLabel: startLabel, endLabel: endLabel,
            points: points, directed: true, arrowStart: false, arrowEnd: true,
            style: .solid, overrideStyle: EdgeStyleOverride()
        )
    }
}

extension NodeLayout {
    /// A node of which only the area and the size of the text matter.
    static func plain(id: String, _ rect: LayoutRect, label: TextBlock) -> NodeLayout {
        NodeLayout(
            id: id, x: rect.x, y: rect.y, width: rect.width, height: rect.height, label: label,
            shape: .rectangle, style: NodeStyle(), hidden: false
        )
    }
}

extension LayoutPoint {
    init(_ x: Float, _ y: Float) {
        self.init(x: x, y: y)
    }
}

extension LayoutRect {
    init(_ x: Float, _ y: Float, _ width: Float, _ height: Float) {
        self.init(x: x, y: y, width: width, height: height)
    }
}
