// MermaidRenderGuardTests.swift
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

/// DoS protection layers (PRD §4.3 / §5.6 / T7).
final class MermaidRenderGuardTests: XCTestCase {

    // T7(a): source over 256 KB is rejected immediately (no FFI call).
    func testOversizedSourceReturnsRenderErrorWithoutRendering() async {
        let oversized = String(repeating: "A", count: MermaidRenderGuard.maxSourceBytes + 1)
        let result = await MermaidRenderGuard.render(code: oversized, format: .vectorSVG)
        guard case let .renderError(message) = result else {
            return XCTFail("expected .renderError for oversized source, got \(result)")
        }
        XCTAssertTrue(message.contains("256 KB"))
    }

    func testAtCapSourceIsNotRejectedByTheSizeGate() async {
        // Exactly at the cap passes the size gate (then fails as a parse error,
        // not the size error — proving the gate boundary is inclusive).
        let atCap = String(repeating: "A", count: MermaidRenderGuard.maxSourceBytes)
        let result = await MermaidRenderGuard.render(code: atCap, format: .vectorSVG)
        if case let .renderError(message) = result {
            XCTAssertFalse(message.contains("256 KB"), "at-cap source must not trip the size gate")
        }
    }

    #if canImport(Cmmdr)
    // T7(b): a source exceeding the 5000-node cap returns ErrTooLarge →
    // .renderError (enforced FFI-side, pre-layout).
    func testNodeCapTrips() async {
        var lines = ["flowchart LR"]
        for i in 0..<6000 { lines.append("N\(i)-->N\(i + 1)") }
        let source = lines.joined(separator: "\n")
        XCTAssertLessThanOrEqual(source.utf8.count, MermaidRenderGuard.maxSourceBytes,
                                 "this case must pass the size gate to exercise the node cap")
        let result = await MermaidRenderGuard.render(code: source, format: .vectorSVG)
        guard case .renderError = result else {
            return XCTFail("expected .renderError (ErrTooLarge) for >5000 nodes, got \(result)")
        }
    }
    #endif

    // T7(c): the timeout mechanism abandons a slow operation.
    func testTimeoutAbandonsSlowOperation() async {
        let result = await MermaidRenderGuard.withTimeout(seconds: 0.05) { () async -> String in
            try? await Task.sleep(nanoseconds: 5_000_000_000) // 5 s — far past the deadline
            return "operation-finished"
        } onTimeout: {
            "timed-out"
        }
        XCTAssertEqual(result, "timed-out")
    }

    func testFastOperationReturnsItsValue() async {
        let result = await MermaidRenderGuard.withTimeout(seconds: 5.0) { () async -> String in
            "fast"
        } onTimeout: {
            "timed-out"
        }
        XCTAssertEqual(result, "fast")
    }

    #if canImport(Cmmdr)
    // A normal MVP render still succeeds through the guard.
    func testNormalRenderSucceedsThroughGuard() async {
        let result = await MermaidRenderGuard.render(code: "flowchart LR\nA-->B", format: .vectorSVG)
        guard case .success = result else {
            return XCTFail("expected .success, got \(result)")
        }
    }
    #endif
}
