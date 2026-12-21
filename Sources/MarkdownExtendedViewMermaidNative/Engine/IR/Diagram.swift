// Diagram.swift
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

/// Every diagram kind a Mermaid source can declare.
///
/// The engine draws only some of them. The others are listed so that a source
/// of an undrawn kind is recognised and named instead of being misread. The raw
/// value is the header keyword that introduces the kind; C4 has several
/// (`C4Context`, `C4Container`, …) and is named by their common prefix.
enum DiagramKind: String, CaseIterable, Sendable {
    case flowchart
    case `class` = "classDiagram"
    case state = "stateDiagram"
    case sequence = "sequenceDiagram"
    case er = "erDiagram"
    case pie
    case mindmap
    case journey
    case timeline
    case gantt
    case requirement = "requirementDiagram"
    case gitGraph
    case c4 = "C4"
    case sankey
    case quadrant = "quadrantChart"
    case zenUML = "zenuml"
    case block
    case packet
    case kanban
    case architecture
    case radar
    case treemap
    case xyChart = "xychart"
}

/// The direction in which a diagram's ranks advance.
enum Direction: Equatable, Sendable {
    case topDown
    case leftRight
    case bottomTop
    case rightLeft

    /// Read a flowchart-style direction token (`TD`, `TB`, `BT`, `LR`, `RL`),
    /// ignoring ASCII case. The token must already be trimmed.
    init?(token: String) {
        switch token.asciiUppercased() {
        case "TD", "TB": self = .topDown
        case "BT": self = .bottomTop
        case "LR": self = .leftRight
        case "RL": self = .rightLeft
        default: return nil
        }
    }

    /// Read a timeline direction token. A timeline accepts only `TD` and `LR`.
    init?(timelineToken token: String) {
        switch token.asciiUppercased() {
        case "TD": self = .topDown
        case "LR": self = .leftRight
        default: return nil
        }
    }
}

/// The parsed form of a diagram, shared by every kind.
///
/// Node-and-edge kinds fill `nodes`, `edges` and `subgraphs`. The other kinds keep
/// their content in the fields named after them. A new graph is an empty top-down
/// flowchart.
///
/// Two sorts of map appear here, and the difference matters. `nodes` is a
/// `SortedMap` because the layout walks it and its result depends on that order.
/// The dictionaries are looked up by key only: never iterate one where the order
/// can reach the output, sort its keys first.
struct Graph: Equatable, Sendable {
    var kind: DiagramKind = .flowchart
    var direction: Direction = .topDown
    /// Nodes by id, iterated in id order.
    var nodes: SortedMap<String, Node> = SortedMap()
    /// Position of each node id in the source, counted from 0.
    var nodeOrder: [String: Int] = [:]
    var edges: [Edge] = []
    var subgraphs: [Subgraph] = []
    var sequenceParticipants: [String] = []
    var sequenceFrames: [SequenceFrame] = []
    var sequenceNotes: [SequenceNote] = []
    var sequenceActivations: [SequenceActivation] = []
    /// First message number when the source asks for numbering.
    var sequenceAutonumber: Int?
    var sequenceBoxes: [SequenceBox] = []
    var stateNotes: [StateNote] = []
    var pieSlices: [PieSlice] = []
    var pieTitle: String?
    var pieShowData = false
    var quadrant: QuadrantData = QuadrantData()
    var ganttTasks: [GanttTask] = []
    var ganttTitle: String?
    /// Section names in source order.
    var ganttSections: [String] = []
    var ganttDisplayMode: String?
    var journeyTitle: String?
    var gitgraph: GitGraphData = GitGraphData()
    var classDefs: [String: NodeStyle] = [:]
    var nodeClasses: [String: [String]] = [:]
    var nodeStyles: [String: NodeStyle] = [:]
    /// Styles by subgraph id.
    var subgraphStyles: [String: NodeStyle] = [:]
    var subgraphClasses: [String: [String]] = [:]
    var nodeLinks: [String: NodeLink] = [:]
    /// Style overrides by index into `edges`.
    var edgeStyles: [Int: EdgeStyleOverride] = [:]
    /// Style applied to every edge without an override of its own.
    var edgeStyleDefault: EdgeStyleOverride?
    var mindmap: MindmapData = MindmapData()
    var xychart: XYChartData = XYChartData()
    var timeline: TimelineData = TimelineData()

    /// Add the node `id` if it is new, then apply the label and shape given.
    ///
    /// A new node is a rectangle labelled with its own id, and takes the next
    /// position in `nodeOrder`. A `nil` label or shape leaves the node's current
    /// one in place.
    mutating func ensureNode(_ id: String, label: String? = nil, shape: NodeShape? = nil) {
        var node: Node
        if let existing = nodes[id] {
            node = existing
        } else {
            node = Node(id: id, label: id, shape: .rectangle)
            nodeOrder[id] = nodeOrder.count
        }
        if let label { node.label = label }
        if let shape { node.shape = shape }
        nodes[id] = node
    }
}
