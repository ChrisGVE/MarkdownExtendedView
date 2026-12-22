// InvariantReport.swift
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

/// Collects the rules that a layout breaks.
///
/// A path is written out only for a rule that is broken.
struct InvariantReport {
    private(set) var errors: [LayoutInvariantError] = []

    /// How far something may reach past the border of the picture.
    private static let tolerance: Float = 0.1

    mutating func add(_ message: String, at path: String) {
        errors.append(LayoutInvariantError(path: path, message: message))
    }

    mutating func checkFinite(_ value: Float, at path: @autoclosure () -> String) {
        if !value.isFinite { add("must be finite", at: path()) }
    }

    mutating func checkFinitePositive(_ value: Float, at path: String) {
        checkFinite(value, at: path)
        if value <= 0 { add("must be positive", at: path) }
    }

    mutating func checkPoint(_ point: LayoutPoint, at path: @autoclosure () -> String) {
        checkFinite(point.x, at: "\(path()).x")
        checkFinite(point.y, at: "\(path()).y")
    }

    /// Check a number pair that is a size.
    private mutating func checkSize(
        width: Float, height: Float, at path: @autoclosure () -> String
    ) {
        checkFinite(width, at: "\(path()).width")
        checkFinite(height, at: "\(path()).height")
        if width < 0 { add("must be non-negative", at: "\(path()).width") }
        if height < 0 { add("must be non-negative", at: "\(path()).height") }
    }

    mutating func checkRect(_ rect: LayoutRect, at path: @autoclosure () -> String) {
        checkPoint(LayoutPoint(x: rect.x, y: rect.y), at: path())
        checkSize(width: rect.width, height: rect.height, at: path())
    }

    mutating func checkTextBlock(_ text: TextBlock, at path: @autoclosure () -> String) {
        checkSize(width: text.width, height: text.height, at: path())
    }

    /// Check the position of a label that exists.
    mutating func checkAnchor(_ anchor: LayoutPoint?, at path: @autoclosure () -> String) {
        guard let anchor else {
            add("label is missing its anchor", at: path())
            return
        }
        checkPoint(anchor, at: path())
    }

    mutating func checkInsideLayout(
        _ rect: LayoutRect, at path: @autoclosure () -> String, layout: Layout
    ) {
        if rect.x < -Self.tolerance || rect.y < -Self.tolerance
            || rect.x + rect.width > layout.width + Self.tolerance
            || rect.y + rect.height > layout.height + Self.tolerance {
            add("rectangle exceeds layout bounds", at: path())
        }
    }
}
