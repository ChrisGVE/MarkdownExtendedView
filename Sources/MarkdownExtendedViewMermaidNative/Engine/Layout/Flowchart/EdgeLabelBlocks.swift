// EdgeLabelBlocks.swift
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

/// The measured labels of all edges, by index into `Graph.edges`.
struct EdgeLabelBlocks {
    /// Labels in the middle of an edge.
    private(set) var center: [TextBlock?] = []
    private(set) var start: [TextBlock?] = []
    private(set) var end: [TextBlock?] = []

    init(_ graph: Graph, theme: Theme, config: LayoutConfig) throws {
        // A long label of a flowchart is wrapped into a narrow block, which is easier to
        // keep apart from other labels.
        var narrowConfig = config
        narrowConfig.maxLabelWidthChars = min(
            config.maxLabelWidthChars, LayoutConstants.flowchartEdgeLabelWrapMaxChars
        )
        func measured(_ text: String?) -> TextBlock? {
            guard let text else { return nil }
            let isNarrow = graph.kind == .flowchart && Self.isLongLine(text)
            return LayoutText.measureLabel(
                text, theme: theme, config: isNarrow ? narrowConfig : config
            )
        }
        for edge in graph.edges {
            try Task.checkCancellation()
            center.append(measured(edge.label))
            start.append(measured(edge.startLabel))
            end.append(measured(edge.endLabel))
        }
    }

    /// Whether a label is long and has no line break of its own.
    private static func isLongLine(_ label: String) -> Bool {
        let text = ScalarText(label)
        return text.count >= LayoutConstants.flowchartEdgeLabelWrapTriggerChars
            && !text.contains("\n") && text.firstRange(of: "<br") == nil
    }
}
