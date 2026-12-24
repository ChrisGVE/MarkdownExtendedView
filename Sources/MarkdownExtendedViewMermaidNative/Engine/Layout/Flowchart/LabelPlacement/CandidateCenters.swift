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
        private(set) var centers: [LayoutPoint] = []
        private var lookup = CenterLookup()

        init(box: LabelBox, bounds: Bounds?) {
            self.box = box
            self.bounds = bounds
        }

        mutating func add(_ center: LayoutPoint) {
            let candidate = box.clamped(center, to: bounds)
            if lookup.contains(near: candidate, in: centers) { return }
            centers.append(candidate)
            lookup.appended(to: centers)
        }

        /// `centers` and those of `others` that are not close to one of them or to one of
        /// `others` before. For a few `others` only: each is compared with all centers.
        static func extend(_ centers: [LayoutPoint], by others: [LayoutPoint]) -> [LayoutPoint] {
            others.reduce(into: centers) { all, candidate in
                if !all.contains(where: { isClose($0, candidate) }) { all.append(candidate) }
            }
        }

        @inline(__always)
        fileprivate static func isClose(_ a: LayoutPoint, _ b: LayoutPoint) -> Bool {
            abs(a.x - b.x) <= 0.35 && abs(a.y - b.y) <= 0.35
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

    /// Finds the centers close to a point.
    ///
    /// The plane is divided into square cells. Each cell belongs to one of the chains, in
    /// which every center refers to the one added before it.
    private struct CenterLookup {
        private static let cellSize: Float = 4

        /// The index of the last center of each chain, or -1. The count is a power of two.
        private var last = [Int32](repeating: -1, count: 64)
        /// For each center, the index of the one before it in its chain, or -1.
        private var previous: [Int32] = []

        func contains(near point: LayoutPoint, in centers: [LayoutPoint]) -> Bool {
            // A little more than the distance in question, for the rounding.
            for x in Self.cell(point.x - 0.4)...Self.cell(point.x + 0.4) {
                for y in Self.cell(point.y - 0.4)...Self.cell(point.y + 0.4) {
                    var index = last[chain(x, y)]
                    while index >= 0 {
                        if CandidateCenters.isClose(centers[Int(index)], point) { return true }
                        index = previous[Int(index)]
                    }
                }
            }
            return false
        }

        /// Take note of the last one of `centers`.
        mutating func appended(to centers: [LayoutPoint]) {
            if centers.count > last.count {
                last = [Int32](repeating: -1, count: last.count * 4)
                previous.removeAll(keepingCapacity: true)
            }
            for index in previous.count..<centers.count {
                let chain = chain(Self.cell(centers[index].x), Self.cell(centers[index].y))
                previous.append(last[chain])
                last[chain] = Int32(index)
            }
        }

        private func chain(_ x: Int, _ y: Int) -> Int {
            (x &* 73_856_093 ^ y &* 19_349_663) & (last.count - 1)
        }

        /// The number of the cell at `position`. It never decreases as the position grows.
        /// A position that is not a number is not close to any other, so its cell does not
        /// matter.
        private static func cell(_ position: Float) -> Int {
            let cell = (position / cellSize).rounded(.down)
            return cell.isNaN ? 0 : Int(Swift.min(Swift.max(cell, -1e9), 1e9))
        }
    }
}
