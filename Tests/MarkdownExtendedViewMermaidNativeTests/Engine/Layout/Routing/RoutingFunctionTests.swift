// RoutingFunctionTests.swift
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

/// Compares the parts of the router with recorded results of the Rust renderer. The
/// layout of each row is given by the order in which a test reads it.
final class RoutingFunctionTests: XCTestCase {
    private static let sides: [EdgeSide] = [.left, .right, .top, .bottom]
    private static let directions: [Direction] = [.topDown, .leftRight, .bottomTop, .rightLeft]

    private static func number(of side: EdgeSide) -> Float {
        Float(sides.firstIndex(of: side) ?? -1)
    }

    private static func numbers(_ choice: EdgeSideChoice) -> [Float] {
        [number(of: choice.start), number(of: choice.end), choice.isBackward ? 1 : 0]
    }

    func testEdgeSides() throws {
        for row in try RoutingRecordings.functions().edgeSides {
            let from = RoutingRecordings.node("a", RoutingRecordings.rect(Array(row[0..<4])))
            let to = RoutingRecordings.node("b", RoutingRecordings.rect(Array(row[4..<8])))
            let choice = Routing.edgeSides(from: from, to: to, direction: Self.directions[Int(row[8])])
            XCTAssertEqual(Self.numbers(choice), Array(row[9...]), "\(row)")
        }
    }

    func testEdgeSidesBalanced() throws {
        for row in try RoutingRecordings.functions().edgeSidesBalanced {
            let shape = RoutingRecordings.shapes[Int(row[8])]
            var loads = SideLoads()
            for (index, count) in row[14..<22].enumerated() {
                for _ in 0..<Int(count) { loads.bump(nodeId: index < 4 ? "a" : "b", side: Self.sides[index % 4]) }
            }
            let choice = Routing.edgeSidesBalanced(
                fromId: "a", toId: "b",
                from: RoutingRecordings.node("a", RoutingRecordings.rect(Array(row[0..<4])), shape: shape),
                to: RoutingRecordings.node("b", RoutingRecordings.rect(Array(row[4..<8])), shape: shape),
                allowLowDegreeBalancing: row[10] == 1, preferOuterSides: row[11] == 1,
                direction: Self.directions[Int(row[9])],
                nodeDegrees: ["a": Int(row[12]), "b": Int(row[13])], sideLoads: loads
            )
            XCTAssertEqual(Self.numbers(choice), Array(row[22...]), "\(row)")
        }
    }

    func testPorts() throws {
        for row in try RoutingRecordings.functions().ports {
            let shape = RoutingRecordings.shapes[Int(row[6])]
            let side = Self.sides[Int(row[7])]
            let node = RoutingRecordings.node("a", RoutingRecordings.rect(Array(row[0..<4])), shape: shape)
            let other = RoutingRecordings.node("b", LayoutRect(x: 0, y: 0, width: row[4], height: row[5]))
            var config = LayoutConfig()
            config.nodeSpacing = row[11]
            config.flowchart.routing.gridCell = row[12]

            let anchor = Routing.anchorPoint(node: node, side: side, offset: row[8])
            let remote = LayoutPoint(x: row[9], y: row[10])
            let results = [
                anchor.x, anchor.y,
                Routing.idealPortPosition(remote: remote, node: node, side: side),
                Routing.portStubLength(config: config, from: node, to: other),
                Routing.routingCellSize(config: config),
            ]
            XCTAssertEqual(results, Array(row[13...]), "\(shape) \(side) \(row)")
        }
    }

    func testSegments() throws {
        for row in try RoutingRecordings.functions().segments {
            let points = RoutingRecordings.points(Array(row[0..<8]))
            let (a, b, c, d) = (points[0], points[1], points[2], points[3])
            let rect = LayoutRect(x: c.x, y: c.y, width: abs(d.x), height: abs(d.y))
            let others = [(c, d), (d, a), (b, d)].map { Routing.Segment(start: $0.0, end: $0.1) }
            let crossings = Routing.edgeCrossings(of: [a, b, c], withExisting: others)
            let results = [
                Routing.segmentsIntersect(a, b, c, d) ? 1 : 0,
                Routing.segmentIntersectsRect(from: a, to: b, rect) ? 1 : 0,
                Routing.collinearOverlapLength(a, b, c, d),
                Float(crossings.crossings), crossings.overlap,
            ]
            XCTAssertEqual(results, Array(row[8...]), "\(row)")
        }
    }

    func testPaths() throws {
        for recorded in try RoutingRecordings.functions().paths {
            let path = RoutingRecordings.points(recorded.path)
            let via = LayoutPoint(x: recorded.via[0], y: recorded.via[1])
            var inserted = path
            Routing.insertLabelViaPoint(via, into: &inserted)
            XCTAssertEqual(inserted, RoutingRecordings.points(recorded.inserted), "\(recorded)")
            XCTAssertEqual(
                Routing.compressPath(path), RoutingRecordings.points(recorded.compressed), "\(recorded)"
            )
            XCTAssertEqual(
                Routing.pathPoint(of: path, atProgress: recorded.progress),
                recorded.point.map { LayoutPoint(x: $0[0], y: $0[1]) }, "\(recorded)"
            )
            XCTAssertEqual(Routing.pathBendCount(path), recorded.bends, "\(recorded)")
            XCTAssertEqual(Routing.pathLength(path), recorded.length, "\(recorded)")
            XCTAssertEqual(
                Routing.polylineDistance(points: path, to: via), recorded.distance ?? .infinity, "\(recorded)"
            )
        }
    }
}
