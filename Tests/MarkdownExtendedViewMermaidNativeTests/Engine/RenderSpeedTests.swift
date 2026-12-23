// RenderSpeedTests.swift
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

import Foundation
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// How long the engine takes to draw each fixture, from the source to the document.
///
/// The printed table is for comparing two versions of the engine on the same machine.
/// The limit is far above any ordinary time, even of a debug build: it only fails when a
/// drawing practically does not end any more.
final class RenderSpeedTests: XCTestCase {

    /// Seconds of processor time that one fixture may take.
    private static let limit = 10.0

    func testEveryFixtureIsDrawnInTime() async throws {
        let kinds = ["flowchart", "class", "state", "er"]
        let sources = try ParserFixtures.sources().filter { name, _ in
            kinds.contains { name.hasPrefix($0 + "/") }
        }
        XCTAssertEqual(sources.count, 16)
        try TextMeasurer.shared.prepare()

        let times = try await withThrowingTaskGroup(of: (String, Double).self) { group in
            for (name, source) in sources {
                group.addTask { (name, try Self.processorTime(of: source)) }
            }
            return try await group.reduce(into: [:]) { $0[$1.0] = $1.1 }
        }
        for (name, seconds) in times.sorted(by: { $0.value > $1.value }) {
            print(String(format: "render time %8.1f ms  ", seconds * 1000) + name)
            XCTAssertLessThan(seconds, Self.limit, name)
        }
    }

    /// The processor time in seconds that this thread spends on drawing `source`. Unlike
    /// the time on the clock, it hardly depends on what else the machine is doing.
    private static func processorTime(of source: String) throws -> Double {
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        _ = try MermaidEngine.renderSVG(source, config: MermaidConfig(theme: .modern))
        return Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1e9
    }
}
