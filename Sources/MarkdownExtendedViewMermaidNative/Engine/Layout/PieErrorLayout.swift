// PieErrorLayout.swift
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

extension Layout {
    /// The picture shown in place of a pie chart when `PieConfig.renderMode` is
    /// `.error`.
    ///
    /// `Float.maximum` ignores a NaN operand, which `max` would let through.
    static func pieError(for graph: Graph, config: LayoutConfig) -> Layout {
        let pie = config.pie
        let viewboxWidth = Float.maximum(pie.errorViewboxWidth, 1.0)
        let viewboxHeight = Float.maximum(pie.errorViewboxHeight, 1.0)
        let renderWidth = Float.maximum(pie.errorRenderWidth, 1.0)
        let derivedHeight = renderWidth * viewboxHeight / viewboxWidth
        let renderHeight = Float.maximum(pie.errorRenderHeight ?? derivedHeight.rounded(), 1.0)
        return Layout(
            kind: graph.kind,
            nodes: SortedMap(),
            edges: [],
            subgraphs: [],
            width: renderWidth,
            height: renderHeight,
            diagram: .error(ErrorLayout(
                viewboxWidth: viewboxWidth,
                viewboxHeight: viewboxHeight,
                renderWidth: renderWidth,
                renderHeight: renderHeight,
                message: pie.errorMessage,
                version: pie.errorVersion,
                textX: pie.errorTextX,
                textY: pie.errorTextY,
                textSize: pie.errorTextSize,
                versionX: pie.errorVersionX,
                versionY: pie.errorVersionY,
                versionSize: pie.errorVersionSize,
                iconScale: pie.iconScale,
                iconTx: pie.iconTx,
                iconTy: pie.iconTy
            ))
        )
    }
}
