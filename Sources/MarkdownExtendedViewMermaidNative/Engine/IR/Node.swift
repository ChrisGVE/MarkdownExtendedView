// Node.swift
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

/// A node of a node-and-edge diagram.
struct Node: Equatable, Sendable {
    var id: String
    var label: String
    var shape: NodeShape
    /// Score of a journey task; unset for every other kind.
    var value: Float?
    var icon: String?
}

/// The outline drawn around a node.
enum NodeShape: Equatable, Sendable {
    case rectangle
    /// The bar of a state diagram fork or join.
    case forkJoin
    case roundRect
    case stadium
    case subroutine
    case cylinder
    case actorBox
    case circle
    case doubleCircle
    case diamond
    case hexagon
    case parallelogram
    /// A parallelogram leaning the other way.
    case parallelogramAlt
    case trapezoid
    /// A trapezoid with the long side on top.
    case trapezoidAlt
    case asymmetric
    case mindmapDefault
    /// A bare label without an outline.
    case text
}

/// A link attached to a node by a `click` or `link` statement.
struct NodeLink: Equatable, Sendable {
    var url: String
    var title: String?
    var target: String?
}

/// Style overrides for a node, a subgraph or a class definition.
///
/// The strings are the source text, unchecked: sanitise them before they reach an
/// SVG attribute or a style sheet.
struct NodeStyle: Equatable, Sendable {
    var fill: String?
    var stroke: String?
    var textColor: String?
    var strokeWidth: Float?
    var strokeDasharray: String?
    var lineColor: String?
}
