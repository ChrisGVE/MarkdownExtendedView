// RenderCancellationTests.swift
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

import os
import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// What happens to a render when nobody waits for it any more.
final class RenderCancellationTests: XCTestCase {

    /// Takes many seconds to lay out.
    private static let longSource = (0..<1500).reduce("flowchart LR") { source, number in
        source + "\nN\(number * 7919 % 1000) -->|label \(number)| N\(number * 104_729 % 997)"
    }

    /// The deadline ends the wait, and the engine stops in the middle of its work.
    func testDeadlineStopsTheEngine() async {
        let stopped = expectation(description: "the engine stopped")
        let message = OSAllocatedUnfairLock<String?>(initialState: nil)
        let outcome: Void?? = await MermaidRenderGuard.withDeadline(seconds: 0.2) {
            await MermaidRenderGuard.detachedValue {
                let result = SwiftRenderBackend().render(
                    code: Self.longSource, format: .vectorSVG, options: MermaidRenderOptions()
                )
                if case let .renderError(text) = result { message.withLock { $0 = text } }
                stopped.fulfill()
            }
        }
        XCTAssertTrue(outcome == nil, "the deadline comes first")
        await fulfillment(of: [stopped], timeout: 20)
        XCTAssertEqual(message.withLock { $0 }, "render cancelled")
    }

    /// Work that cannot be interrupted, such as that of the prebuilt renderer, does not
    /// hold up the caller.
    func testDeadlineDoesNotWaitForWorkThatGoesOn() async {
        let release = DispatchSemaphore(value: 0)
        let ended = expectation(description: "the work ended")
        let isReleased = OSAllocatedUnfairLock(initialState: false)
        let outcome: Void?? = await MermaidRenderGuard.withDeadline(seconds: 0.05) {
            await MermaidRenderGuard.detachedValue {
                // Ends by itself when the test fails, instead of blocking for ever.
                let wasReleased = release.wait(timeout: .now() + 10) == .success
                isReleased.withLock { $0 = wasReleased }
                ended.fulfill()
            }
        }
        XCTAssertTrue(outcome == nil)
        release.signal()
        await fulfillment(of: [ended], timeout: 20)
        XCTAssertTrue(isReleased.withLock { $0 }, "the caller waited until the work gave up")
    }

    func testValueArrivesWithoutCancellation() async {
        let value = await MermaidRenderGuard.detachedValue { 42 }
        XCTAssertEqual(value, 42)
    }

    /// A value made after the cancellation is dropped, even one that is made at once.
    func testCancelledTaskGetsNoValue() async {
        for _ in 0..<200 {
            let value = await Task {
                withUnsafeCurrentTask { $0?.cancel() }
                return await MermaidRenderGuard.detachedValue { Task.isCancelled }
            }.value
            XCTAssertNotEqual(value, true)
        }
    }

    func testFinishedRenderIsCached() async {
        let source = "flowchart LR\nA --> B"
        let options = MermaidRenderOptions(nodeSpacing: 42)
        let result = await MermaidRenderGuard.render(code: source, format: .vectorSVG, options: options)
        let cached = MermaidRenderGuard.cachedResult(code: source, format: .vectorSVG, options: options)
        guard case let .success(.svg(svg), _) = result, case let .success(.svg(stored), _)? = cached else {
            return XCTFail("expected a drawing, got \(result)")
        }
        XCTAssertEqual(stored, svg)
    }

    func testAbandonedRendersAreNotCached() async {
        let options = MermaidRenderOptions(nodeSpacing: 41)
        func cached() -> MermaidRenderResult? {
            MermaidRenderGuard.cachedResult(code: Self.longSource, format: .vectorSVG, options: options)
        }
        let late = await MermaidRenderGuard.render(
            code: Self.longSource, format: .vectorSVG, options: options, timeoutSeconds: 0.05
        )
        guard case .renderError("Render timed out.") = late else { return XCTFail("\(late)") }
        XCTAssertNil(cached())

        let task = Task {
            await MermaidRenderGuard.render(
                code: Self.longSource, format: .vectorSVG, options: options, timeoutSeconds: 60
            )
        }
        try? await Task.sleep(nanoseconds: 50_000_000)
        task.cancel()
        guard case .renderError = await task.value else { return XCTFail("the render went on") }
        XCTAssertNil(cached())
    }
}
