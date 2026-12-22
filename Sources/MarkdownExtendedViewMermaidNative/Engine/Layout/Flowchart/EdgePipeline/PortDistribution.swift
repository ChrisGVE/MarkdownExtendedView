// PortDistribution.swift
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

/// Spreads the edge ends of one track, keeping each as near as possible to where its
/// edge would cross the side if it were straight.
struct PortDistribution {
    let candidates: [PortCandidate]
    let config: LayoutConfig
    let nodeLength: Float
    let nodeStart: Float
    /// Space without ports at each end of the track.
    let pad: Float
    /// Length of the track between the two pads.
    let usable: Float
    /// Least distance between two ports.
    let minSeparation: Float
    let routingCell: Float

    /// - Parameter labeledCount: Number of candidates whose edge has a label.
    init(
        track: PortTrack, node: NodeLayout, candidates: [PortCandidate], labeledCount: Int,
        config: LayoutConfig
    ) {
        self.candidates = candidates
        self.config = config
        nodeLength = track.length(on: node)
        nodeStart = track.start(on: node)
        let flowchart = config.flowchart
        pad = Float.maximum(
            Float.minimum(nodeLength * flowchart.portPadRatio, flowchart.portPadMax), flowchart.portPadMin
        )
        usable = Float.maximum(nodeLength - 2 * pad, 1)
        routingCell = Routing.routingCellSize(config: config)
        minSeparation = Self.minSeparation(
            count: Float(candidates.count), labeledCount: Float(labeledCount), usable: usable,
            routingCell: routingCell
        )
    }

    /// The wanted distance between two ports, as far as the track has room for it.
    private static func minSeparation(
        count: Float, labeledCount: Float, usable: Float, routingCell: Float
    ) -> Float {
        let nominal = usable / (count + 1)
        let boost = 1
            + Float.minimum(labeledCount * 0.07, 0.35)
            + Float.minimum(Float.maximum(count - 3, 0) * 0.03, 0.25)
        let gridFloor = routingCell > 0 ? routingCell * 0.85 : 0
        let desired = Float.maximum(nominal * boost, gridFloor)
        let feasible = count <= 1 ? usable : usable / (count - 0.15)
        return Float.minimum(desired, Float.maximum(feasible, nominal))
    }

    /// The offset of each candidate from the middle of the track, in the order of
    /// `candidates`.
    func offsets() -> [Float] {
        let order = candidates.indices.sorted { first, second in
            let (a, b) = (candidates[first].otherPosition, candidates[second].otherPosition)
            if a < b { return true }
            if a > b { return false }
            return first < second
        }
        let positions = separated(desiredPositions(order))
        let count = Float(candidates.count)
        let snapsToGrid = config.flowchart.routing.snapPortsToGrid
            && routingCell > 0
            && minSeparation >= routingCell * 0.75
        let sideBias = config.flowchart.portSideBias
        let sideBiasScale = candidates.count > 2 ? 1 + Float.minimum((count - 2) * 0.08, 0.6) : 1

        var offsets = [Float](repeating: 0, count: candidates.count)
        for (rank, (index, position)) in zip(order, positions).enumerated() {
            var offset = position - nodeLength / 2
            if snapsToGrid {
                offset = (offset / routingCell).rounded(.toNearestOrAwayFromZero) * routingCell
            }
            if sideBias != 0 {
                offset += sideBias * sideBiasScale * (Float(rank) - (count - 1) / 2)
            }
            offsets[index] = offset
        }
        return offsets
    }

    /// The wanted position of each port, from the start of the track, in the order of
    /// `order`: a mean of the port's own best position and an even spread. The more
    /// the best positions differ, the more they count.
    private func desiredPositions(_ order: [Int]) -> [Float] {
        var low = Float.greatestFiniteMagnitude
        var high = -Float.greatestFiniteMagnitude
        for candidate in candidates {
            low = Float.minimum(low, candidate.otherPosition)
            high = Float.maximum(high, candidate.otherPosition)
        }
        let span = Float.maximum(high - low, 0)
        let spanFraction = usable > 1 ? Float.minimum(span / usable, 2) : 1
        let positionWeight = Routing.clamp(0.5 + 0.35 * spanFraction, from: 0.5, to: 0.85)
        let rankWeight = 1 - positionWeight
        let count = Float(candidates.count)
        return order.enumerated().map { rank, index in
            let positionInNode = candidates[index].otherPosition - nodeStart
            let ownPart = Routing.clamp((positionInNode - pad) / usable, from: 0, to: 1)
            let rankPart = (Float(rank) + 0.5) / count
            return pad + (ownPart * positionWeight + rankPart * rankWeight) * usable
        }
    }

    /// Move ascending positions apart by `minSeparation`: up from the first one, then
    /// down from the last one so that all stay on the track.
    private func separated(_ positions: [Float]) -> [Float] {
        var result = positions
        for index in result.indices {
            let floor = index == 0 ? pad : result[index - 1] + minSeparation
            result[index] = Float.maximum(result[index], floor)
        }
        for index in result.indices.reversed() {
            let ceiling = index == result.count - 1 ? pad + usable : result[index + 1] - minSeparation
            result[index] = Float.minimum(result[index], ceiling)
        }
        return result
    }
}
