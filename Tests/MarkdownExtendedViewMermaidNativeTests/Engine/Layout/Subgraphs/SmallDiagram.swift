// SmallDiagram.swift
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

import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// A small diagram with placed nodes, for results that can be told without a recording.
struct SmallDiagram {
    var graph = Graph()
    var nodes = SortedMap<String, NodeLayout>()

    mutating func add(
        _ id: String, x: Float, y: Float, width: Float = 30, height: Float = 20
    ) {
        graph.ensureNode(id)
        var node = RankingFixtures.node(id, width: width, height: height)
        node.x = x
        node.y = y
        nodes[id] = node
    }

    func node(_ id: String) throws -> NodeLayout {
        try XCTUnwrap(nodes[id])
    }
}
