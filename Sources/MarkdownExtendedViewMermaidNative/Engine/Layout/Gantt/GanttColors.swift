// GanttColors.swift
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

/// The colours of the sections and bars of a Gantt chart.
struct GanttColors {
    /// The colours for tasks outside of all sections, in turn.
    private let palette: [String]
    /// The colour of each section by its name. The last of several sections with the same
    /// name counts.
    private var sectionColors: [String: String] = [:]

    /// Give `sections` colours all around the colour circle, starting from the border
    /// colour of `theme`.
    ///
    /// Throws `CancellationError`.
    init(theme: Theme, sections: [String]) throws {
        palette = [theme.primaryBorderColor, "#0ea5e9", "#10b981", "#6366f1", "#f97316"]
        let step = 360.0 / Float(max(sections.count, 1))
        for (index, name) in sections.enumerated() {
            try Task.checkCancellation()
            let turned = ColorMath.adjustColor(theme.primaryBorderColor, hue: step * Float(index))
            sectionColors[name] = Self.shift(turned, saturation: 60.0, lightness: 55.0, strength: 0.4)
        }
    }

    /// The colour of `section`, or of the task at `index` when it is in none.
    func base(ofSection section: String?, taskAt index: Int) -> String {
        section.flatMap { sectionColors[$0] } ?? palette[index % palette.count]
    }

    /// The pale colour behind the rows of a section with the colour `base`.
    func band(_ base: String) -> String {
        Self.shift(base, saturation: 20.0, lightness: 92.0, strength: 0.7)
    }

    /// The colour of the bar of a task, where `base` is that of its section.
    func task(_ status: GanttStatus?, base: String) -> String {
        let known = ColorMath.parseColorToHSL(base)
        let base = known == nil ? palette[0] : base
        let color = known ?? ColorMath.parseColorToHSL(base)
        switch status {
        case .none: return base
        case .done: return Self.shift(base, saturation: 30.0, lightness: 80.0, strength: 0.7)
        case .active: return Self.shift(base, saturation: 70.0, lightness: 52.0, strength: 0.6)
        case .crit: return color.map { Self.signal(hue: 0.0, $0, lightness: 45.0...60.0) } ?? "#ef4444"
        case .milestone: return color.map { Self.signal(hue: 45.0, $0, lightness: 50.0...65.0) } ?? "#f59e0b"
        }
    }

    /// A strong colour of the given hue, about as light as `color`.
    private static func signal(
        hue: Float, _ color: ColorMath.HSL, lightness range: ClosedRange<Float>
    ) -> String {
        let saturation = Float.maximum(color.saturation, 65.0)
        // Not-a-number stays as it is, which `Float.minimum` would replace.
        var lightness = color.lightness
        if lightness < range.lowerBound { lightness = range.lowerBound }
        if lightness > range.upperBound { lightness = range.upperBound }
        let numbers = [hue, saturation, lightness].map { SVGNumber.text($0, places: .ten) }
        return "hsl(\(numbers[0]), \(numbers[1])%, \(numbers[2])%)"
    }

    /// `color` moved towards a saturation and a lightness; `strength` 1 reaches them.
    ///
    /// Text that is no colour stays as it is.
    private static func shift(
        _ color: String, saturation: Float, lightness: Float, strength: Float
    ) -> String {
        guard let base = ColorMath.parseColorToHSL(color) else { return color }
        return ColorMath.adjustColor(
            color, saturation: (saturation - base.saturation) * strength,
            lightness: (lightness - base.lightness) * strength
        )
    }
}
