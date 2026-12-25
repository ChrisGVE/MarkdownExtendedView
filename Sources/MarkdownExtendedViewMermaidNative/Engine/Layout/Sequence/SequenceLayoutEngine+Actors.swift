// SequenceLayoutEngine+Actors.swift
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

extension SequenceLayoutEngine {

    /// The x of the lifeline of a participant.
    static func laneCenter(_ node: NodeLayout) -> Float {
        node.x + node.width / 2
    }

    /// The participant boxes at the top. All have the same size.
    static func placeActors(
        _ participants: [String], labels: MessageLabels, _ input: Input
    ) throws -> SortedMap<String, NodeLayout> {
        var blocks: [(node: Node, label: TextBlock)] = []
        var labelHeight: Float = 0
        for id in participants {
            try Task.checkCancellation()
            guard let node = input.graph.nodes[id] else {
                throw MermaidError.internalFailure(reason: "participant '\(id)' has no node")
            }
            let label = input.measure(node.label)
            labelHeight = Float.maximum(labelHeight, label.height)
            blocks.append((node, label))
        }

        let width = input.metrics.actorMinWidth
        let height = actorHeight(labelHeight: labelHeight, input)
        let centers = try laneCenters(participants, labels: labels, input)
        var nodes = SortedMap<String, NodeLayout>()
        for ((id, block), center) in zip(zip(participants, blocks), centers) {
            nodes[id] = NodeLayout(
                id: id, x: center - width / 2, y: 0, width: width, height: height,
                label: block.label, shape: block.node.shape,
                style: NodeStyles.resolveNodeStyle(id, graph: input.graph),
                link: input.graph.nodeLinks[id], hidden: false
            )
        }
        return nodes
    }

    /// The height of the participant boxes when their tallest label has `labelHeight`.
    static func actorHeight(labelHeight: Float, _ input: Input) -> Float {
        Float.maximum(labelHeight + input.metrics.actorPadY * 2, input.metrics.actorMinHeight)
    }

    /// The x of every lifeline.
    ///
    /// Neighbours move apart when a label of a message between them needs the space.
    private static func laneCenters(
        _ participants: [String], labels: MessageLabels, _ input: Input
    ) throws -> [Float] {
        guard !participants.isEmpty else { return [] }
        let metrics = input.metrics
        let width = metrics.actorMinWidth
        let pitch = Float.maximum(metrics.lanePitch, (width + width) * 0.5 + metrics.minLaneGap)
        var pitches = [Float](repeating: pitch, count: participants.count - 1)
        let indices = Dictionary(
            zip(participants, participants.indices), uniquingKeysWith: { _, last in last }
        )

        for (edge, label) in zip(input.graph.edges, labels.center) {
            try Task.checkCancellation()
            guard let label, let from = indices[edge.from], let to = indices[edge.to],
                abs(from - to) == 1
            else { continue }
            let left = min(from, to)
            // The left centre is subtracted again below, which rounds the result.
            let base = left == 0
                ? width * 0.5 : width * 0.5 + pitches[..<left].reduce(0, +)
            let labelEnd = base + metrics.lanePitch * 0.5 + label.width * 0.5
            let rightCenter = labelEnd + metrics.noteGapX
            let current = base + pitches[left]
            pitches[left] = Float.maximum(pitches[left], rightCenter - base)
            pitches[left] = Float.maximum(pitches[left], current - base)
        }

        var centers = [width * 0.5]
        for pitch in pitches { centers.append((centers.last ?? 0) + pitch) }
        return centers
    }
}
