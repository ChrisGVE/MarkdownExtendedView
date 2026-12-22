// CenterLabelPasses.swift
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

extension LabelPlacement {
    /// Set `labelAnchor` of every edge that has a label.
    static func resolveCenterLabels(
        of edges: inout [EdgeLayout], in scene: Scene, bounds: Bounds?
    ) throws {
        guard edges.contains(where: { $0.label != nil }) else { return }
        let padding = EdgeLabelPadding.center(for: scene.kind)
        var labels = CenterLabels(edges: edges, padding: padding)
        let obstacles = CenterLabelObstacles(
            scene: scene, bounds: bounds, paths: labels.paths, padding: padding
        )
        let isFlowchart = scene.kind == .flowchart

        // Outside of flowcharts, a label that the router has placed stays there.
        let locked = isFlowchart
            ? [Bool](repeating: false, count: edges.count)
            : boxesPlacedByRouter(in: &labels, bounds: bounds)
        try placeCenterLabels(
            &labels, locked: locked, around: obstacles, fontSize: scene.fontSize,
            bundleFractions: isFlowchart
                ? edgeLabelBundleFractions(edges)
                : [Float?](repeating: nil, count: edges.count)
        )
        if isFlowchart {
            try deoverlapFlowchartCenterLabels(&labels, around: obstacles, fontSize: scene.fontSize)
        }
        try tightenCenterLabelGaps(&labels, locked: locked, around: obstacles)
        try enforceCenterLabelAttachmentCaps(&labels, locked: locked, around: obstacles)
        if isFlowchart {
            try nudgeFlowchartLabelsClearOfOwnPaths(&labels, bounds: bounds)
            var separated = labels
            try deoverlapFlowchartCenterLabels(
                &separated, around: obstacles, fontSize: scene.fontSize
            )
            if labels.overlapScore.isImproved(by: separated.overlapScore) {
                labels = separated
            }
            // Separating labels can move one closer to its own edge. This comes last,
            // so that no label ends up on top of the path it belongs to.
            try nudgeFlowchartLabelsClearOfOwnPaths(&labels, bounds: bounds)
        }
        for index in edges.indices {
            edges[index].labelAnchor = labels.centers[index]
        }
    }

    /// Move the labels that already have a place inside `bounds`, and tell for each
    /// edge whether its label has one.
    private static func boxesPlacedByRouter(
        in labels: inout CenterLabels, bounds: Bounds?
    ) -> [Bool] {
        labels.boxes.indices.map { index in
            guard let (box, center) = labels.placed(index) else { return false }
            labels.centers[index] = box.clamped(center, to: bounds)
            return true
        }
    }
}
