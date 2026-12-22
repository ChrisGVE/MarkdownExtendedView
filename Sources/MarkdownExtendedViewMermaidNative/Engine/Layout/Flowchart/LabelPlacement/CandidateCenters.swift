// CandidateCenters.swift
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
    /// Places to try for one label, each at least 0.35 away from the others along
    /// one of the axes and inside the bounds, if there are any.
    struct CandidateCenters {
        let box: LabelBox
        let bounds: Bounds?
        private(set) var centers: [LayoutPoint]

        init(box: LabelBox, bounds: Bounds?, centers: [LayoutPoint] = []) {
            self.box = box
            self.bounds = bounds
            self.centers = centers
        }

        mutating func add(_ center: LayoutPoint) {
            let candidate = box.clamped(center, to: bounds)
            for center in centers
            where abs(center.x - candidate.x) <= 0.35 && abs(center.y - candidate.y) <= 0.35 {
                return
            }
            centers.append(candidate)
        }

        /// Add the places `normals` steps across and `tangents` steps along the path
        /// from `anchor`. The steps are given in label sizes, and `normalPad` and
        /// `tangentPad` are added to the size.
        mutating func addSweep(
            around anchor: PathAnchor, tangents: [Float], normals: [Float],
            normalPad: Float = 0, tangentPad: Float = 0
        ) {
            let normalX = -anchor.directionY
            let normalY = anchor.directionX
            let stepNormal = (abs(normalX) > abs(normalY)
                ? box.width + box.padding.x : box.height + box.padding.y) + normalPad
            let stepTangent = (abs(anchor.directionX) > abs(anchor.directionY)
                ? box.width + box.padding.x : box.height + box.padding.y) + tangentPad
            for tangent in tangents {
                let baseX = anchor.x + anchor.directionX * stepTangent * tangent
                let baseY = anchor.y + anchor.directionY * stepTangent * tangent
                for normal in normals {
                    add(
                        LayoutPoint(
                            x: baseX + normalX * stepNormal * normal,
                            y: baseY + normalY * stepNormal * normal
                        )
                    )
                }
            }
        }

        /// Add the places on both sides of the path at which the box is `gaps` away
        /// from the tangent at `anchor`, `tangents` label sizes along the path.
        mutating func addBands(around anchor: PathAnchor, tangents: [Float], gaps: [Float]) {
            let normalX = -anchor.directionY
            let normalY = anchor.directionX
            let stepTangent = abs(anchor.directionX) > abs(anchor.directionY)
                ? box.width + box.padding.x : box.height + box.padding.y
            let extent = box.extent(alongX: normalX, y: normalY)
            for tangent in tangents {
                let baseX = anchor.x + anchor.directionX * stepTangent * tangent
                let baseY = anchor.y + anchor.directionY * stepTangent * tangent
                for gap in gaps {
                    let offset = extent + gap
                    add(LayoutPoint(x: baseX + normalX * offset, y: baseY + normalY * offset))
                    add(LayoutPoint(x: baseX - normalX * offset, y: baseY - normalY * offset))
                }
            }
        }
    }
}
