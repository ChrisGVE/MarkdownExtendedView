// Limits.swift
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

import CoreGraphics

/// Bounds on the work one render may do and on the size of its output.
///
/// They keep a hostile or careless source from exhausting time or memory. The
/// size of the source text is bounded earlier, by `MermaidRenderGuard`.
enum Limits {
    /// Most nodes a node-and-edge diagram may have.
    static let maxNodes = 5000

    /// Most work units any other diagram may have.
    ///
    /// A work unit is one element of the collections the diagram is made of: for
    /// a sequence diagram, its participants, messages, frames, notes and
    /// activations together; for a mindmap, its nodes; for a pie chart, its
    /// slices.
    static let maxWorkUnits = 5000

    /// Longest side of a PNG, in pixels.
    static let maxPNGDimension = 8192

    /// Pixels per user unit in a PNG. Fixed, so that a source renders to the same
    /// picture on every device.
    static let pngScale: CGFloat = 2
}
