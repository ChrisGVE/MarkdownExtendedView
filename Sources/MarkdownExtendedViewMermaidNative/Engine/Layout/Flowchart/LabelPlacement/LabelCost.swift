// LabelCost.swift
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
    /// What a place for a label costs. `secondary` decides between places whose
    /// `primary` cost is the same.
    struct LabelCost: Equatable {
        var primary: Float
        var secondary: Float

        static let unplaced = LabelCost(primary: .infinity, secondary: .infinity)

        /// `candidate_better` of the Rust renderer. Costs that differ by no more than
        /// a millionth are the same.
        func isBetter(than best: LabelCost) -> Bool {
            if primary + 1e-6 < best.primary { return true }
            return abs(primary - best.primary) <= 1e-6 && secondary + 1e-6 < best.secondary
        }
    }

    /// Tells while a cost is summed up whether it is already too high.
    ///
    /// All parts of a cost are positive or 0, so a sum never decreases, not even through
    /// rounding: what holds for a first part of it, or with some parts left out, holds
    /// for the whole.
    struct CostLimit {
        /// The primary cost that has to be beaten.
        let best: Float
        /// What will be added to the primary cost at the end.
        var surcharge: Float = 0

        static let none = CostLimit(best: .infinity)

        /// Whether no primary cost from `partial` upwards can be better than `best`, whatever
        /// the secondary cost.
        func isExceeded(by partial: Float) -> Bool {
            partial + surcharge - best > 1e-6
        }
    }

    /// How much the labels of a diagram cover each other.
    struct CenterLabelOverlapScore: Equatable {
        /// Number of overlapping pairs.
        var count: Int
        var total: Float
        var max: Float

        /// `rects` are the areas of the labels.
        init(rects: [LayoutRect]) {
            count = 0
            total = 0
            max = 0
            for (index, rect) in rects.enumerated() {
                for other in rects[(index + 1)...] {
                    let overlap = overlapArea(rect, other)
                    if overlap > labelOverlapWideThreshold {
                        count += 1
                        total += overlap
                        max = Float.maximum(max, overlap)
                    }
                }
            }
        }

        func isImproved(by other: CenterLabelOverlapScore) -> Bool {
            if other.count != count { return other.count < count }
            if other.max + 0.1 < max { return true }
            return abs(other.max - max) <= 0.1 && other.total + 0.1 < total
        }
    }
}
