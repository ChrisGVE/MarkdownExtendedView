// RectGeometry.swift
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
    /// `value` held between `low` and `high`; NaN stays NaN.
    @inline(__always)
    static func clamp(_ value: Float, _ low: Float, _ high: Float) -> Float {
        if value < low { return low }
        if value > high { return high }
        return value
    }

    static func overlapArea(_ a: LayoutRect, _ b: LayoutRect) -> Float {
        let x0 = Float.maximum(a.x, b.x)
        let y0 = Float.maximum(a.y, b.y)
        let x1 = Float.minimum(a.x + a.width, b.x + b.width)
        let y1 = Float.minimum(a.y + a.height, b.y + b.height)
        return Float.maximum(x1 - x0, 0) * Float.maximum(y1 - y0, 0)
    }

    /// How many of `obstacles` cover more than `threshold` of `rect`, and how much
    /// they cover together.
    static func overlapStats(
        _ rect: LayoutRect, _ obstacles: RectIndex, threshold: Float
    ) -> (count: Int, area: Float) {
        var count = 0
        var area: Float = 0
        obstacles.forEach(near: rect) { index in
            let overlap = overlapArea(rect, obstacles.rects[index])
            if overlap > threshold {
                count += 1
                area += overlap
            }
        }
        return (count, area)
    }

    /// Distance between two rectangles; 0 when they touch.
    static func rectGap(_ a: LayoutRect, _ b: LayoutRect) -> Float {
        let dx = intervalGap(a.x, a.x + a.width, b.x, b.x + b.width)
        let dy = intervalGap(a.y, a.y + a.height, b.y, b.y + b.height)
        return (dx * dx + dy * dy).squareRoot()
    }

    @inline(__always)
    private static func intervalGap(
        _ aLow: Float, _ aHigh: Float, _ bLow: Float, _ bHigh: Float
    ) -> Float {
        if aHigh < bLow { return bLow - aHigh }
        if bHigh < aLow { return aLow - bHigh }
        return 0
    }

    static func inflateRect(_ rect: LayoutRect, by pad: Float) -> LayoutRect {
        if pad <= 0 { return rect }
        return LayoutRect(
            x: rect.x - pad, y: rect.y - pad,
            width: rect.width + pad * 2, height: rect.height + pad * 2
        )
    }

    /// Area of the part of `rect` that lies outside the picture.
    static func outsideArea(_ rect: LayoutRect, _ bounds: Bounds) -> Float {
        let area = Float.maximum(rect.width, 0) * Float.maximum(rect.height, 0)
        if area <= 0 { return 0 }
        let x0 = Float.maximum(rect.x, 0)
        let y0 = Float.maximum(rect.y, 0)
        let x1 = Float.minimum(rect.x + rect.width, bounds.width)
        let y1 = Float.minimum(rect.y + rect.height, bounds.height)
        return area - Float.maximum(x1 - x0, 0) * Float.maximum(y1 - y0, 0)
    }

    /// Sort `items` by a number, keeping the order of items whose numbers are equal
    /// or cannot be compared.
    static func sortedStably<Item>(
        _ items: [Item], descending: Bool = false, by key: (Item) -> Float
    ) -> [Item] {
        let keyed = items.enumerated().map { (index: $0.offset, key: key($0.element)) }
        let sorted = keyed.sorted { a, b in
            if a.key < b.key { return !descending }
            if b.key < a.key { return descending }
            return a.index < b.index
        }
        return sorted.map { items[$0.index] }
    }
}
