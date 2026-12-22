// RouteContext.swift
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
/// Everything the router needs to know about one edge and its surroundings.
struct RouteContext: Sendable {
    var fromId: String
    var toId: String
    /// The boxes to connect. For an end at a subgraph they differ from the node named
    /// by the id.
    var from: NodeLayout
    var to: NodeLayout
    var direction: Direction
    var config: LayoutConfig
    /// The obstacles that also make up the routing grid, in the same order.
    var obstacles: [Obstacle]
    var labelObstacles: [Obstacle]
    /// Connect the two stubs directly, without looking for a better path.
    var fastRoute = false
    /// How far to move the path sideways, to keep parallel edges apart.
    var baseOffset: Float = 0
    var startSide: EdgeSide
    var endSide: EdgeSide
    var startOffset: Float = 0
    var endOffset: Float = 0
    var stubLength: Float
    /// How much to cut from each end, to make room for an arrowhead.
    var startInset: Float = 0
    var endInset: Float = 0
    /// Between otherwise equal paths, prefer the shorter one to the one with fewer bends.
    var preferShorterTies = true
    /// Id, in `labelObstacles`, of the place reserved for this edge's own label.
    var preferredLabelId: String?
    /// The point that the path should pass because the label goes there.
    var preferredLabelCenter: LayoutPoint?
    /// The place reserved for the label when the path should stay clear of it.
    var preferredLabelObstacle: Obstacle?
    var preferredLabelClearance: Float = 0
    /// Bend the final path through `preferredLabelCenter` if it does not pass there.
    var forcePreferredLabelVia = true
    /// Search a second, coarser grid when the first one gives no clean path.
    var coarseGridRetry = true

    /// The place reserved for the label, with its clearance.
    var preferredLabelZone: LayoutRect? {
        preferredLabelObstacle.map {
            Routing.expanded($0.rect, by: Float.maximum(preferredLabelClearance, 0))
        }
    }
}
