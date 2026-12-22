// WorkUnitsTests.swift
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

final class WorkUnitsTests: XCTestCase {

    private func assertLimit(
        _ limit: Int, _ kind: DiagramKind, line: UInt = #line,
        fill: (_ graph: inout Graph, _ count: Int) -> Void
    ) {
        var graph = Graph()
        graph.kind = kind
        fill(&graph, limit)
        XCTAssertEqual(WorkUnits.count(in: graph), limit, line: line)
        XCTAssertNoThrow(try WorkUnits.check(graph), line: line)

        graph = Graph()
        graph.kind = kind
        fill(&graph, limit + 1)
        XCTAssertThrowsError(try WorkUnits.check(graph), line: line) {
            XCTAssertEqual($0 as? MermaidError, .tooLarge, line: line)
        }
    }

    private func edge(_ index: Int) -> Edge {
        Edge(from: "a", to: "b", label: nil, directed: true, arrowStart: false, arrowEnd: true, style: .solid)
    }

    func testNodesOfRankedDiagrams() {
        for kind in [DiagramKind.flowchart, .class, .state, .er] {
            assertLimit(Limits.maxNodes, kind) { graph, count in
                for index in 0..<count { graph.ensureNode("n\(index)", label: nil, shape: nil) }
            }
        }
    }

    func testParsedFlowchart() throws {
        let source = "flowchart LR\n" + (0...Limits.maxNodes).map { "n\($0)\n" }.joined()
        let graph = try MermaidParser.parse(source).graph
        XCTAssertThrowsError(try WorkUnits.check(graph))
        XCTAssertNoThrow(try WorkUnits.check(MermaidParser.parse("flowchart LR\nA-->B").graph))
    }

    func testMessagesOfSequence() {
        assertLimit(Limits.maxWorkUnits, .sequence) { graph, count in
            graph.edges = (0..<count).map(edge)
        }
    }

    func testAllPartsOfSequenceCount() {
        var graph = Graph()
        graph.kind = .sequence
        graph.sequenceParticipants = ["a", "b"]
        graph.edges = [edge(0)]
        graph.sequenceFrames = [SequenceFrame(kind: .loop, sections: [], startIdx: 0, endIdx: 1)]
        graph.sequenceNotes = [SequenceNote(position: .over, participants: ["a"], label: "", index: 0)]
        graph.sequenceActivations = [SequenceActivation(participant: "a", index: 0, kind: .activate)]
        graph.ensureNode("a", label: nil, shape: nil)
        XCTAssertEqual(WorkUnits.count(in: graph), 6)
    }

    func testMindmapNodesCountOnce() {
        assertLimit(Limits.maxWorkUnits, .mindmap) { graph, count in
            for index in 0..<count {
                graph.ensureNode("n\(index)", label: nil, shape: nil)
                graph.mindmap.nodes.append(MindmapNode(
                    id: "n\(index)", label: "", level: 1, section: nil, nodeType: .default,
                    icon: nil, cssClass: nil, children: []
                ))
            }
        }
    }

    func testGanttTasks() {
        assertLimit(Limits.maxWorkUnits, .gantt) { graph, count in
            graph.ganttTasks = (0..<count).map {
                GanttTask(
                    id: "t\($0)", label: "", start: nil, duration: nil, after: nil,
                    section: nil, status: nil
                )
            }
        }
    }

    func testEventsOfOneTimelineMoment() {
        assertLimit(Limits.maxWorkUnits, .timeline) { graph, count in
            graph.timeline.events = [
                TimelineEvent(time: "now", events: Array(repeating: "e", count: count - 1), section: nil),
            ]
        }
    }

    func testValuesOfOneChartSeries() {
        assertLimit(Limits.maxWorkUnits, .xyChart) { graph, count in
            graph.xychart.series = [
                XYSeries(kind: .bar, label: nil, values: Array(repeating: 1, count: count - 1)),
            ]
        }
    }

    func testSlicesAndPoints() {
        assertLimit(Limits.maxWorkUnits, .pie) { graph, count in
            graph.pieSlices = Array(repeating: PieSlice(label: "", value: 1), count: count)
        }
        assertLimit(Limits.maxWorkUnits, .quadrant) { graph, count in
            graph.quadrant.points = Array(repeating: QuadrantPoint(label: "", x: 0, y: 0), count: count)
        }
    }
}
