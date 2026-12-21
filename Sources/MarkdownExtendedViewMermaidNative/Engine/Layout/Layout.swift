// Layout.swift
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

/// The positioned form of a diagram, ready to be drawn as SVG or PNG.
///
/// Every length is in user units, with the origin at the top left and `y`
/// growing downwards. All geometry is `Float`: the port reproduces 32-bit
/// arithmetic, and `Double` would round differently.
struct Layout: Equatable, Sendable {
    var kind: DiagramKind
    /// Positioned nodes by id, iterated in id order.
    var nodes: SortedMap<String, NodeLayout>
    var edges: [EdgeLayout]
    var subgraphs: [SubgraphLayout]
    var width: Float
    var height: Float
    var diagram: DiagramData
}

/// The part of a layout that depends on the diagram kind.
///
/// Mindmaps, class, state and entity-relationship diagrams use `graph`, like
/// flowcharts.
enum DiagramData: Equatable, Sendable {
    case graph(stateNotes: [StateNoteLayout])
    case sequence(SequenceData)
    case pie(PieData)
    case quadrant(QuadrantLayout)
    case gantt(GanttLayout)
    case gitGraph(GitGraphLayout)
    case xyChart(XYChartLayout)
    case timeline(TimelineLayout)
    case journey(JourneyLayout)
    case error(ErrorLayout)
}

/// A position in user units.
struct LayoutPoint: Equatable, Sendable {
    var x: Float
    var y: Float
}

/// A rectangle in user units, given by its top left corner and its size.
struct LayoutRect: Equatable, Sendable {
    var x: Float
    var y: Float
    var width: Float
    var height: Float
}

/// Text broken into lines, with the size it takes when drawn.
struct TextBlock: Equatable, Sendable {
    var lines: [String]
    var width: Float
    var height: Float
}

/// A positioned node; `x` and `y` are its top left corner.
struct NodeLayout: Equatable, Sendable {
    var id: String
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var label: TextBlock
    var shape: NodeShape
    var style: NodeStyle
    var link: NodeLink?
    /// Index into `Layout.subgraphs` when the node stands for a subgraph.
    var anchorSubgraph: Int?
    /// Whether the node only takes part in the layout and is not drawn.
    var hidden: Bool
    var icon: String?
}

/// A routed edge.
struct EdgeLayout: Equatable, Sendable {
    var from: String
    var to: String
    var label: TextBlock?
    var startLabel: TextBlock?
    var endLabel: TextBlock?
    /// Centre of the label.
    var labelAnchor: LayoutPoint?
    var startLabelAnchor: LayoutPoint?
    var endLabelAnchor: LayoutPoint?
    /// The route, from the source node to the target node.
    var points: [LayoutPoint]
    var directed: Bool
    var arrowStart: Bool
    var arrowEnd: Bool
    var arrowStartKind: EdgeArrowhead?
    var arrowEndKind: EdgeArrowhead?
    var startDecoration: EdgeDecoration?
    var endDecoration: EdgeDecoration?
    var style: EdgeStyle
    var overrideStyle: EdgeStyleOverride
}

/// A positioned subgraph; `x` and `y` are its top left corner.
struct SubgraphLayout: Equatable, Sendable {
    var label: String
    var labelBlock: TextBlock
    /// Ids of the member nodes.
    var nodes: [String]
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var style: NodeStyle
    var icon: String?
}

/// A positioned note of a state diagram.
struct StateNoteLayout: Equatable, Sendable {
    var x: Float
    var y: Float
    var width: Float
    var height: Float
    var label: TextBlock
    var position: StateNotePosition
    /// Id of the state the note is attached to.
    var target: String
}

/// The picture Mermaid shows in place of a diagram it cannot draw.
///
/// Text and icon positions are in the coordinates of the view box, whose size can
/// differ from the size at which the picture is rendered.
struct ErrorLayout: Equatable, Sendable {
    var viewboxWidth: Float
    var viewboxHeight: Float
    var renderWidth: Float
    var renderHeight: Float
    var message: String
    var version: String
    var textX: Float
    var textY: Float
    var textSize: Float
    var versionX: Float
    var versionY: Float
    var versionSize: Float
    var iconScale: Float
    var iconTx: Float
    var iconTy: Float
}
