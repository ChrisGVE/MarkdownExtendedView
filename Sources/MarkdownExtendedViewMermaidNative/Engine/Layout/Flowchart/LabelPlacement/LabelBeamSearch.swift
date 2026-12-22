// LabelBeamSearch.swift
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
    /// Chooses one candidate for each label of a small group so that no two overlap.
    ///
    /// The labels are assigned one after the other. After each label only the
    /// cheapest partial assignments, the beam, are kept and extended.
    ///
    /// All storage is allocated once, for the largest group, and used again for every
    /// group. An assignment is copied only when it is kept: until then it is a
    /// reference to the assignment it extends and the candidate it adds.
    struct LabelBeamSearch {
        /// Larger groups are not searched.
        static let maxComponentSize = 12
        private static let maxBeamWidth = 108
        private static let maxCandidateLimit = 112

        /// Assignments of the labels handled so far. Each takes up `maxComponentSize`
        /// places in `choices` and in `rects`.
        private struct Beam {
            var count = 0
            var primary = ContiguousArray<Float>(repeating: 0, count: maxBeamWidth)
            var drift = ContiguousArray<Float>(repeating: 0, count: maxBeamWidth)
            /// The candidate of each label, in the order of the group. It is 0 for the
            /// labels still to come, and these are the same ones in every assignment.
            var choices = ContiguousArray<Int>(repeating: 0, count: maxBeamWidth * maxComponentSize)
            /// The areas of the assigned labels, in the order of assignment.
            var rects = ContiguousArray<LayoutRect>(
                repeating: LayoutRect(x: 0, y: 0, width: 0, height: 0),
                count: maxBeamWidth * maxComponentSize
            )

            mutating func reset(componentSize: Int) {
                count = 1
                primary[0] = 0
                drift[0] = 0
                for position in 0..<componentSize { choices[position] = 0 }
            }
        }

        /// An assignment of `beam` extended by one more label.
        private struct Extension {
            var state: Int
            var candidate: Int
            var primary: Float
            var drift: Float
        }

        private var beam = Beam()
        private var nextBeam = Beam()
        private var extensions = ContiguousArray<Extension>()

        init() {
            extensions.reserveCapacity(Self.maxBeamWidth * Self.maxCandidateLimit)
        }

        /// The index of the chosen candidate for every entry in `component`, or `nil`
        /// when the search found no assignment without overlaps.
        mutating func solve(
            _ component: [Int], candidates: [[FlowchartCenterCandidate]],
            entries: [FlowchartCenterLabelEntry], enforceCenterBand: Bool
        ) throws -> [(entry: Int, candidate: Int)]? {
            let order = Self.assignmentOrder(of: component, candidates: candidates, entries: entries)
            let beamWidth = Self.beamWidth(componentSize: component.count)
            let candidateLimit = Self.candidateLimit(componentSize: component.count)
            beam.reset(componentSize: component.count)
            for (depth, position) in order.enumerated() {
                try Task.checkCancellation()
                let index = component[position]
                extend(
                    by: candidates[index], limit: candidateLimit, depth: depth,
                    initialPose: entries[index].initialPose, enforceCenterBand: enforceCenterBand
                )
                if extensions.isEmpty { return nil }
                sortExtensions(position: position, componentSize: component.count)
                keepBest(
                    beamWidth, candidates: candidates[index], depth: depth, position: position,
                    componentSize: component.count
                )
            }
            return component.enumerated().map { position, index in (index, beam.choices[position]) }
        }

        private static func beamWidth(componentSize: Int) -> Int {
            switch componentSize {
            case 0, 1: return 1
            case 2: return 36
            case 3...4: return 64
            case 5...6: return 84
            default: return maxBeamWidth
            }
        }

        private static func candidateLimit(componentSize: Int) -> Int {
            switch componentSize {
            case 0, 1: return 48
            case 2...4: return 72
            case 5...7: return 92
            default: return maxCandidateLimit
            }
        }

        /// The positions in `component` in the order of assignment: the labels with the
        /// fewest good places come first.
        private static func assignmentOrder(
            of component: [Int], candidates: [[FlowchartCenterCandidate]],
            entries: [FlowchartCenterLabelEntry]
        ) -> [Int] {
            struct Freedom {
                var counts: [Int]
                var area: Float
            }
            let freedom = component.map { index -> Freedom in
                let all = candidates[index]
                let central = all.filter(\.isWithinHardMax)
                let isClear = { (candidate: FlowchartCenterCandidate) in
                    candidate.nodeOverlapCount == 0
                }
                let counts = [
                    central.count, all.filter(isClear).count, central.filter(isClear).count,
                    all.count,
                ]
                return Freedom(
                    counts: counts, area: entries[index].box.width * entries[index].box.height
                )
            }
            return component.indices.sorted { a, b in
                if freedom[a].counts != freedom[b].counts {
                    return freedom[a].counts.lexicographicallyPrecedes(freedom[b].counts)
                }
                if freedom[a].area > freedom[b].area { return true }
                if freedom[b].area > freedom[a].area { return false }
                return a < b
            }
        }

        /// Fill `extensions` with every assignment in the beam extended by each of
        /// `candidates` that overlaps none of its labels.
        private mutating func extend(
            by candidates: [FlowchartCenterCandidate], limit: Int, depth: Int,
            initialPose: PathPose, enforceCenterBand: Bool
        ) {
            extensions.removeAll(keepingCapacity: true)
            for state in 0..<beam.count {
                let rects = state * Self.maxComponentSize..<state * Self.maxComponentSize + depth
                for index in 0..<min(limit, candidates.count) {
                    let distance = candidates[index].centerDistance
                    if enforceCenterBand && distance.isFinite
                        && distance > candidates[index].band.hardMax { continue }
                    let rect = candidates[index].rect
                    if overlapsAny(in: rects, rect) { continue }
                    var primary = beam.primary[state]
                    candidates[index].addCost(to: &primary, initialPose: initialPose)
                    for other in rects {
                        let gap = rectGap(beam.rects[other], rect)
                        if gap < 4 {
                            let shortage = 4 - gap
                            primary += shortage * shortage * 0.08
                        }
                    }
                    extensions.append(
                        Extension(
                            state: state, candidate: index, primary: primary,
                            drift: beam.drift[state] + candidates[index].cost.secondary
                        )
                    )
                }
            }
        }

        private func overlapsAny(in range: Range<Int>, _ rect: LayoutRect) -> Bool {
            for index in range
            where overlapArea(beam.rects[index], rect) > labelOverlapWideThreshold {
                return true
            }
            return false
        }

        /// Sort `extensions` by cost, then by the choices in the order of the group.
        private mutating func sortExtensions(position: Int, componentSize: Int) {
            let choices = beam.choices
            extensions.sort { a, b in
                if a.primary < b.primary { return true }
                if b.primary < a.primary { return false }
                if a.drift < b.drift { return true }
                if b.drift < a.drift { return false }
                for slot in 0..<componentSize {
                    let (aChoice, bChoice) = slot == position
                        ? (a.candidate, b.candidate)
                        : (
                            choices[a.state * Self.maxComponentSize + slot],
                            choices[b.state * Self.maxComponentSize + slot]
                        )
                    if aChoice != bChoice { return aChoice < bChoice }
                }
                return false
            }
        }

        /// Make the first `width` extensions the new beam.
        private mutating func keepBest(
            _ width: Int, candidates: [FlowchartCenterCandidate], depth: Int, position: Int,
            componentSize: Int
        ) {
            nextBeam.count = min(width, extensions.count)
            for state in 0..<nextBeam.count {
                let kept = extensions[state]
                let source = kept.state * Self.maxComponentSize
                let target = state * Self.maxComponentSize
                nextBeam.primary[state] = kept.primary
                nextBeam.drift[state] = kept.drift
                for slot in 0..<componentSize {
                    nextBeam.choices[target + slot] = beam.choices[source + slot]
                }
                for slot in 0..<depth {
                    nextBeam.rects[target + slot] = beam.rects[source + slot]
                }
                nextBeam.choices[target + position] = kept.candidate
                nextBeam.rects[target + depth] = candidates[kept.candidate].rect
            }
            swap(&beam, &nextBeam)
        }
    }
}

extension LabelPlacement.FlowchartCenterCandidate {
    /// Add what this candidate costs, apart from what it costs beside other labels.
    ///
    /// The terms are added one by one: another grouping would round differently.
    @inline(__always)
    fileprivate func addCost(
        to primary: inout Float, initialPose: LabelPlacement.PathPose
    ) {
        primary += cost.primary
        if ownGap.isFinite {
            if ownGap > 3.5 {
                let over = ownGap - 3.5
                primary += over * over * 1.2
            }
            if ownGap < 1.1 {
                let under = 1.1 - ownGap
                primary += under * under * 16
            }
            if ownGap <= LabelPlacement.OwnEdgeGap.touch { primary += 48 }
        }
        if centerDistance.isFinite {
            let relative = Float.maximum(centerDistance / Float.maximum(band.target, 1e-3), 0)
            if relative < 0.92 {
                let shortage = 0.92 - relative
                primary += shortage * shortage * 4.5
            }
            if centerDistance > band.softMax {
                let over = centerDistance - band.softMax
                primary += over * over * 2
            }
            if centerDistance > band.hardMax {
                primary += (centerDistance - band.hardMax) * 14
            }
            if relative > 1 {
                let excess = relative - 1
                primary += excess * excess * 0.75
            }
        }
        primary += abs(pose.along - initialPose.along) * 0.26
        primary += abs(pose.signedDistance - initialPose.signedDistance) * 0.02
        if nodeOverlapCount > 0 {
            primary += Float(nodeOverlapCount) * 2
            primary += nodeOverlapArea * 0.005
        }
    }
}
