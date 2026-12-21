// GitGraphLayoutTypes.swift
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

/// The positioned content of a git graph.
struct GitGraphLayout: Equatable, Sendable {
    var branches: [GitGraphBranchLayout]
    var commits: [GitGraphCommitLayout]
    var arrows: [GitGraphArrowLayout]
    var width: Float
    var height: Float
    var offsetX: Float
    var offsetY: Float
    var maxPos: Float
    var direction: Direction
}

/// A positioned branch line.
struct GitGraphBranchLayout: Equatable, Sendable {
    var name: String
    var index: Int
    /// Position across the direction of growth.
    var pos: Float
    var label: GitGraphBranchLabelLayout
}

/// The label at the start of a branch, with its background.
struct GitGraphBranchLabelLayout: Equatable, Sendable {
    var bgX: Float
    var bgY: Float
    var bgWidth: Float
    var bgHeight: Float
    var textX: Float
    var textY: Float
    var textWidth: Float
    var textHeight: Float
}

/// A positioned commit.
struct GitGraphCommitLayout: Equatable, Sendable {
    var id: String
    var seq: Int
    var branchIndex: Int
    var x: Float
    var y: Float
    /// Position along the direction of growth.
    var axisPos: Float
    var commitType: GitGraphCommitType
    var customType: GitGraphCommitType?
    var tags: [GitGraphTagLayout]
    var label: GitGraphCommitLabelLayout?
}

/// The label of a commit, with its background.
struct GitGraphCommitLabelLayout: Equatable, Sendable {
    var text: String
    var textX: Float
    var textY: Float
    var bgX: Float
    var bgY: Float
    var bgWidth: Float
    var bgHeight: Float
    var transform: GitGraphTransform?
}

/// A tag attached to a commit.
struct GitGraphTagLayout: Equatable, Sendable {
    var text: String
    var textX: Float
    var textY: Float
    /// The outline of the tag.
    var points: [LayoutPoint]
    var holeX: Float
    var holeY: Float
    var transform: GitGraphTransform?
}

/// A translation and a rotation about a centre, applied to a label or a tag.
struct GitGraphTransform: Equatable, Sendable {
    var translateX: Float
    var translateY: Float
    var rotateDeg: Float
    var rotateCx: Float
    var rotateCy: Float
}

/// A line between two commits.
struct GitGraphArrowLayout: Equatable, Sendable {
    /// SVG path data.
    var path: String
    var colorIndex: Int
}
