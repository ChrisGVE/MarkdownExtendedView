// Edge.swift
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

/// A connection between two nodes, or a message of a sequence diagram.
struct Edge: Equatable, Sendable {
    var from: String
    var to: String
    var label: String?
    var startLabel: String?
    var endLabel: String?
    var directed: Bool
    var arrowStart: Bool
    var arrowEnd: Bool
    var arrowStartKind: EdgeArrowhead?
    var arrowEndKind: EdgeArrowhead?
    var startDecoration: EdgeDecoration?
    var endDecoration: EdgeDecoration?
    var style: EdgeStyle
}

/// How the line of an edge is drawn.
enum EdgeStyle: Equatable, Sendable {
    case solid
    case dotted
    case thick
}

/// A mark at the end of an edge other than an arrowhead.
enum EdgeDecoration: Equatable, Sendable {
    case circle
    case cross
    case diamond
    case diamondFilled
    /// `||`, exactly one.
    case crowsFootOne
    /// `o|`, zero or one.
    case crowsFootZeroOne
    /// `|{`, one or many.
    case crowsFootMany
    /// `o{`, zero or many.
    case crowsFootZeroMany
}

/// An arrowhead specific to class diagrams.
enum EdgeArrowhead: Equatable, Sendable {
    case openTriangle
    case classDependency
}

/// Style set on an edge by a `linkStyle` statement.
///
/// The strings are the source text, unchecked: sanitise them before they reach an
/// SVG attribute or a style sheet.
struct EdgeStyleOverride: Equatable, Sendable {
    var stroke: String?
    var strokeWidth: Float?
    var dasharray: String?
    var labelColor: String?
}
