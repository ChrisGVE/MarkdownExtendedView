// RouteOrder.swift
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

/// Decides in which order the edges are routed. An edge avoids the earlier ones, so
/// those that matter most for the shape of the drawing go first.
enum RouteOrder {
    /// What the order depends on, for one edge.
    private struct Entry {
        /// Edges with a lower number go first.
        var priority: Int
        var span: EdgeSpan
        /// Index into `Graph.edges`.
        var edge: Int

        var squaredLength: Float { span.cross * span.cross + span.main * span.main }
    }

    /// The indexes of the edges that have both nodes, in the order of routing.
    ///
    /// Fewer than ten edges go by length, the longest first. More go by priority,
    /// then by length, except in a drawing where at least a quarter of them run
    /// steeply across the direction of the diagram: there, straight ones go first.
    static func routeOrder(graph: Graph, ends: [EdgeEnds?], layoutNodeCount: Int) -> [Int] {
        let edgeCount = graph.edges.count
        let isDense = graph.kind == .flowchart && edgeCount >= 18 && edgeCount * 2 >= layoutNodeCount * 3
        var entries: [Entry] = []
        for (index, edge) in graph.edges.enumerated() {
            guard let ends = ends[index] else { continue }
            entries.append(Entry(
                priority: priority(of: edge, ends: ends, graph: graph, isDense: isDense),
                span: EdgeSpan(ends, direction: graph.direction), edge: index
            ))
        }
        let steepCount = entries.filter { $0.span.cross > $0.span.main * 0.8 }.count
        let usesPriority = edgeCount >= 10
        if usesPriority && steepCount * 4 >= edgeCount {
            entries.sort(by: isStraighter)
        } else {
            entries.sort { a, b in
                if usesPriority && a.priority != b.priority { return a.priority < b.priority }
                let shortFirst = usesPriority && isDense
                return inOrder(a.squaredLength, b.squaredLength, ascending: shortFirst) ?? (a.edge < b.edge)
            }
        }
        return entries.map(\.edge)
    }

    /// Order by priority, then by the distance across the diagram, the shortest
    /// first, then by the distance along it, the longest first.
    private static func isStraighter(_ a: Entry, _ b: Entry) -> Bool {
        if a.priority != b.priority { return a.priority < b.priority }
        return inOrder(a.span.cross, b.span.cross, ascending: true)
            ?? inOrder(a.span.main, b.span.main, ascending: false)
            ?? (a.edge < b.edge)
    }

    /// Whether `a` comes before `b`; `nil` when neither comes first.
    private static func inOrder(_ a: Float, _ b: Float, ascending: Bool) -> Bool? {
        if a < b { return ascending }
        if a > b { return !ascending }
        return nil
    }

    private static func priority(of edge: Edge, ends: EdgeEnds, graph: Graph, isDense: Bool) -> Int {
        let isBackward = Routing.edgeSides(from: ends.from, to: ends.to, direction: graph.direction).isBackward
        let isDotted = edge.style == .dotted
        let hasLabel = edge.label != nil
        switch graph.kind {
        case .class:
            if edge.arrowStartKind == .openTriangle || edge.arrowEndKind == .openTriangle { return 0 }
            return isDotted || hasLabel || isBackward ? 1 : 2
        case .state:
            if isBackward { return 0 }
            return hasLabel || isDotted ? 1 : 2
        default:
            if isDotted { return isDense ? 1 : 2 }
            return hasLabel || isBackward ? 1 : 0
        }
    }
}
