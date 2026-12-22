// LongGraphSourceTests.swift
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

/// Feeds long sources to the parsers of class, state and entity-relationship
/// diagrams.
final class LongGraphSourceTests: XCTestCase {

    /// A source of `length` bytes: `unit` repeated between `head` and `tail`. A `#`
    /// in the head stands for a name that takes half of the length.
    private struct Shape {
        var head: String
        var unit: String
        var tail = ""

        func source(length: Int) -> String {
            let name = String(repeating: "n", count: head.contains("#") ? length / 2 : 0)
            let start = head.replacingOccurrences(of: "#", with: name)
            let room = length - start.utf8.count - tail.utf8.count
            return start + String(repeating: unit, count: room / unit.utf8.count) + tail
        }
    }

    private static let classShapes = [
        Shape(head: "", unit: "A--B\n"), Shape(head: "A ", unit: "<", tail: " B"),
        Shape(head: "A ", unit: "-", tail: "B"), Shape(head: "A ", unit: "\"1", tail: " -- B"),
        Shape(head: "class A{", unit: "a;", tail: "}"), Shape(head: "class A{\n", unit: "a()b\n"),
        Shape(head: "class #{\n", unit: "a\n"), Shape(head: "", unit: "class "),
        Shape(head: "class A\n", unit: "A:a\n"), Shape(head: "class A{\n", unit: ")(", tail: "\n}"),
        Shape(head: "class A{\n", unit: "<<a>>\n"), Shape(head: "class A", unit: " as "),
    ]

    private static let erShapes = [
        Shape(head: "", unit: "A--B\n"), Shape(head: "A ", unit: "|", tail: "--B"),
        Shape(head: "A ||--", unit: "{", tail: " B"), Shape(head: "#{\n", unit: "a\n"),
        Shape(head: "", unit: "A{a}\n"), Shape(head: "A", unit: "."), Shape(head: "", unit: "\"\"{\n"),
    ]

    private static let stateShapes = [
        Shape(head: "", unit: "A-->B\n"), Shape(head: "", unit: "A:a\n"), Shape(head: "", unit: "A:a;"),
        Shape(head: "state #{\n", unit: "[*]-->[*]\n"), Shape(head: "state #{\n", unit: "A-->B\n--\n"),
        Shape(head: "state A{", unit: "B-->C;", tail: "}"), Shape(head: "state A{\n", unit: "--\n"),
        Shape(head: "", unit: "state A{\n"), Shape(head: "", unit: "state A{\n}\n"),
        Shape(head: "", unit: "state A{B-->C}\n"), Shape(head: "", unit: "state A{};"),
        Shape(head: "", unit: "note left of A:a\n"), Shape(head: "", unit: "state "),
        Shape(head: "state A ", unit: "<<"), Shape(head: "A", unit: ":::a"), Shape(head: "A", unit: ":"),
        Shape(head: "A ", unit: "<-", tail: " B"), Shape(head: "class # a\n", unit: "class A b\n"),
        Shape(head: "class #", unit: ",", tail: " a"), Shape(head: "", unit: "classDef a b:c\n"),
    ]

    /// Shapes that would take quadratic time and are refused beyond a limit.
    private static let refusedShapes = [
        Shape(head: "", unit: "state A{"), Shape(head: "", unit: "state A{}"),
    ]

    /// Each shape is parsed at two lengths, one four times the other: linear time
    /// grows by 4 and quadratic time by 16.
    private func assertLinearTime(_ header: String, _ shapes: [Shape]) {
        let long = MermaidRenderGuard.maxSourceBytes / 16
        DispatchQueue.concurrentPerform(iterations: shapes.count) { index in
            let sources = [long / 4, long].map { length in
                ScalarText(header + "\n" + shapes[index].source(length: length))
            }
            // A disturbed measurement gets two more chances; quadratic time fails all.
            let isLinear = (0..<3).contains { _ in
                let times = sources.map { source in
                    Self.processorTime { _ = try? MermaidParser.parseUnchecked(source) }
                }
                return times[1] < times[0] * 8 + 0.005
            }
            XCTAssertTrue(isLinear, "\(header) \(shapes[index])")
        }
    }

    /// The processor time, in seconds, that this thread spends on `work`.
    private static func processorTime(of work: () -> Void) -> Double {
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        work()
        return Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1e9
    }

    func testLongClassDiagrams() {
        assertLinearTime("classDiagram", Self.classShapes)
    }

    func testLongERDiagrams() {
        assertLinearTime("erDiagram", Self.erShapes)
    }

    func testLongStateDiagrams() {
        assertLinearTime("stateDiagram", Self.stateShapes)
    }

    // MARK: Limits

    private func error(of statements: String) -> MermaidError? {
        do {
            _ = try MermaidParser.parseUnchecked(ScalarText("stateDiagram\n\(statements)"))
            return nil
        } catch {
            return error as? MermaidError
        }
    }

    func testDeepCompositeStatesOnOneLineAreTooLarge() {
        for shape in Self.refusedShapes {
            XCTAssertEqual(error(of: shape.source(length: StateParser.maxExpansion / 8)), .tooLarge)
        }
        XCTAssertNil(error(of: Shape(head: "", unit: "state A{").source(length: 800)))
    }

    func testManyStatesInManyCompositeStatesAreTooLarge() {
        let depth = 600
        let nesting = String(repeating: "state A{\n", count: depth)
        func states(_ count: Int) -> String {
            (0..<count).map { "state s\($0)\n" }.joined()
        }
        XCTAssertNil(error(of: nesting + states(20)))
        XCTAssertEqual(error(of: nesting + states(StateParser.maxExpansion / depth + 1)), .tooLarge)
    }

    func testManyClassAssignmentsAreTooLarge() {
        let names = Array(repeating: "a", count: 600).joined(separator: ",")
        XCTAssertEqual(error(of: "class \(names) \(names)"), .tooLarge)
    }

    func testCancelledTaskStopsTheParser() async {
        for header in ["classDiagram", "erDiagram", "stateDiagram"] {
            let task = Task {
                withUnsafeCurrentTask { $0?.cancel() }
                _ = try MermaidParser.parse("\(header)\nA --> B")
            }
            do {
                try await task.value
                XCTFail("\(header) was parsed")
            } catch {
                XCTAssertTrue(error is CancellationError, header)
            }
        }
    }

    /// The label is as long as all descriptions together, not longer with each.
    func testManyDescriptions() throws {
        let source = "stateDiagram\n" + String(repeating: "A : a\n", count: 1_000)
        let label = try MermaidParser.parse(source).graph.nodes["A"]?.label
        XCTAssertEqual(label, "A\n---" + String(repeating: "\na", count: 1_000))
    }
}
