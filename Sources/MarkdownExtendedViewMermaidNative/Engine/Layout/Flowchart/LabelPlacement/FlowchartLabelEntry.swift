// FlowchartLabelEntry.swift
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
    /// A centre label of a flowchart while overlaps between such labels are resolved.
    struct FlowchartCenterLabelEntry {
        let edgeIndex: Int
        let box: LabelBox
        let path: PathOutline
        /// The point of the path nearest to where the label was.
        let initialCenter: LayoutPoint
        let initialPose: PathPose
        var currentCenter: LayoutPoint
        /// The places the label may move to.
        let candidates: [LayoutPoint]

        var currentObstacleRect: LayoutRect {
            box.obstacleRect(at: currentCenter, kind: .flowchart)
        }
    }

    static func flowchartEntries(
        of labels: CenterLabels, bounds: Bounds?, fontSize: Float
    ) throws -> [FlowchartCenterLabelEntry] {
        var entries: [FlowchartCenterLabelEntry] = []
        for index in labels.boxes.indices {
            guard let (box, placedCenter) = labels.placed(index) else { continue }
            try Task.checkCancellation()
            let path = labels.paths[index]
            let center = box.clamped(placedCenter, to: bounds)
            let anchor = path.nearestAnchor(to: center) ?? edgeLabelAnchor(on: path.points)
            let initialCenter = LayoutPoint(x: anchor.x, y: anchor.y)
            entries.append(
                FlowchartCenterLabelEntry(
                    edgeIndex: index, box: box, path: path, initialCenter: initialCenter,
                    initialPose: path.pose(of: initialCenter)
                        ?? PathPose(along: 0.5, signedDistance: 0),
                    currentCenter: center,
                    candidates: flowchartCenterLabelCandidates(
                        for: box, on: path, near: center, bounds: bounds, fontSize: fontSize
                    )
                )
            )
        }
        return entries
    }

    private static let flowchartNormalSteps: [Float] = [
        0.45, -0.45, 0.8, -0.8, 1.2, -1.2, 0.25, -0.25, 1.8, -1.8, 2.5, -2.5, 3.4, -3.4, 4.4,
        -4.4, 5.6, -5.6, 7.0, -7.0, 0.0,
    ]
    private static let flowchartTangentSteps: [Float] = [
        0.0, 0.22, -0.22, 0.55, -0.55, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, 2.8, -2.8,
    ]

    private static func flowchartCenterLabelCandidates(
        for box: LabelBox, on path: PathOutline, near center: LayoutPoint, bounds: Bounds?,
        fontSize: Float
    ) -> [LayoutPoint] {
        var candidates = CandidateCenters(box: box, bounds: bounds)
        candidates.add(center)
        var anchors = searchAnchors(on: path.points, near: center, terminalSegments: true)
        if let pose = path.pose(of: center) {
            anchors = anchorsNearest(to: pose.along, among: anchors, on: path)
        }
        for anchor in anchors {
            candidates.addSweep(
                around: anchor, tangents: flowchartTangentSteps, normals: flowchartNormalSteps,
                normalPad: Float.maximum(fontSize * 0.25, box.padding.y),
                tangentPad: Float.maximum(fontSize * 0.35, box.padding.x)
            )
        }
        return candidates.centers
    }

    /// At most 6 of `anchors`, the nearest along the path first: those within 0.18 of
    /// its length from the position `along`, and at least 3 where there are as many.
    private static func anchorsNearest(
        to along: Float, among anchors: [PathAnchor], on path: PathOutline
    ) -> [PathAnchor] {
        let scored = anchors.map { anchor -> (anchor: PathAnchor, distance: Float) in
            let pose = path.pose(of: LayoutPoint(x: anchor.x, y: anchor.y))
            return (anchor, abs((pose?.along ?? along) - along))
        }
        var nearest: [PathAnchor] = []
        for (anchor, distance) in sortedStably(scored, by: \.distance) {
            if distance <= 0.18 || nearest.count < 3 { nearest.append(anchor) }
            if nearest.count >= 6 { break }
        }
        return nearest
    }
}

extension LabelPlacement.FlowchartCenterLabelEntry {
    init(
        edgeIndex: Int, box: LabelPlacement.LabelBox, path: [LayoutPoint], initialCenter: LayoutPoint,
        initialPose: LabelPlacement.PathPose, currentCenter: LayoutPoint, candidates: [LayoutPoint]
    ) {
        self.init(
            edgeIndex: edgeIndex, box: box, path: LabelPlacement.PathOutline(path),
            initialCenter: initialCenter, initialPose: initialPose, currentCenter: currentCenter,
            candidates: candidates
        )
    }
}
