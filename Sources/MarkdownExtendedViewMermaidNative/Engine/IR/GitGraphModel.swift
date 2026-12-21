// GitGraphModel.swift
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

/// The kind of a commit, which selects its marker.
enum GitGraphCommitType: Equatable, Sendable {
    case normal
    case reverse
    case highlight
    case merge
    case cherryPick
}

/// A commit of a git graph.
struct GitGraphCommit: Equatable, Sendable {
    var id: String
    var message: String?
    /// Position in creation order, counted from 0.
    var seq: Int
    var commitType: GitGraphCommitType
    /// The type requested in the source. When set, it selects the marker.
    var customType: GitGraphCommitType?
    var tags: [String]
    /// Ids of the parent commits; two for a merge.
    var parents: [String]
    var branch: String
    /// Whether the id comes from the source rather than being generated.
    var customId: Bool
}

/// A branch of a git graph.
struct GitGraphBranch: Equatable, Sendable {
    var name: String
    /// Position requested in the source.
    var order: Float?
    /// Position in creation order, counted from 0.
    var insertionIndex: Int
}

/// The content of a git graph.
struct GitGraphData: Equatable, Sendable {
    var mainBranch = ""
    var commits: [GitGraphCommit] = []
    var branches: [GitGraphBranch] = []
}
