// OwnPathNudge.swift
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
    /// Move each label that covers its own edge by the shortest step that clears it.
    static func nudgeFlowchartLabelsClearOfOwnPaths(
        _ labels: inout CenterLabels, bounds: Bounds?
    ) throws {
        var rects = labels.boxes.indices.map { index in
            labels.placed(index).map { $0.box.withoutPadding.rect(at: $0.center) }
        }
        for index in labels.boxes.indices {
            guard let (box, center) = labels.placed(index), let rect = rects[index],
                pathIntersectsRect(labels.paths[index].points, rect)
            else { continue }
            try Task.checkCancellation()
            let textBox = box.withoutPadding
            guard let nudged = nudgedCenter(
                of: textBox, from: center, path: labels.paths[index].points, bounds: bounds,
                overlap: { rect in
                    var overlap: Float = 0
                    for (other, otherRect) in rects.enumerated() where other != index {
                        if let otherRect { overlap += overlapArea(rect, otherRect) }
                    }
                    return overlap
                }
            ) else { continue }
            labels.centers[index] = nudged
            rects[index] = textBox.rect(at: nudged)
        }
    }

    private static let nudgeDirections: [(x: Float, y: Float)] = [
        (0, -1), (0, 1), (-1, 0), (1, 0),
        (-0.707, -0.707), (0.707, -0.707), (-0.707, 0.707), (0.707, 0.707),
    ]

    /// The cheapest place among those at the smallest distance from `center` at which
    /// any place is clear of `path`, or `nil` when none is within reach.
    private static func nudgedCenter(
        of box: LabelBox, from center: LayoutPoint, path: [LayoutPoint], bounds: Bounds?,
        overlap: (LayoutRect) -> Float
    ) -> LayoutPoint? {
        for step in nudgeSteps(for: box) {
            var best: LayoutPoint?
            var bestCost = Float.infinity
            for direction in nudgeDirections {
                let moved = LayoutPoint(
                    x: center.x + direction.x * step, y: center.y + direction.y * step
                )
                let candidate = box.clamped(moved, to: bounds)
                let rect = box.rect(at: candidate)
                if pathIntersectsRect(path, rect) { continue }
                let outside = bounds.map { outsideArea(rect, $0) } ?? 0
                let cost = step + overlap(rect) * 10 + outside * 20
                if cost < bestCost {
                    bestCost = cost
                    best = candidate
                }
            }
            if let best { return best }
        }
        return nil
    }

    /// The distances to try, up to about the larger side of the label: a large label
    /// on a short edge has to move by half its size and more to clear it.
    private static func nudgeSteps(for box: LabelBox) -> some Sequence<Float> {
        let reach = Float.maximum(Float.maximum(box.width, box.height) + 48, 64)
        let far = sequence(first: Float(40)) { step in
            // Adding 8 no longer changes a number above about 1e8.
            let next = step + 8
            return next > step ? next : nil
        }
        let near: [Float] = [2, 4, 6, 8, 12, 16, 24, 32]
        return [AnySequence(near), AnySequence(far.lazy.prefix(while: { $0 <= reach }))].joined()
    }
}
