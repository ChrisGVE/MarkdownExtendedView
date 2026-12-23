// MermaidRenderGuard.swift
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

/// DoS bounds for the native render path (PRD §4.3 / §5.6 / T7).
///
/// Three layers:
///   1. **Source-size cap:** sources over 256 KB are rejected immediately, before
///      any renderer runs.
///   2. **Node cap:** the renderers enforce a 5000-node bound before the layout
///      (`MermaidRenderOptions.maxNodes` default) — the TRUE compute bound; an oversized
///      diagram gives `.renderError`.
///   3. **Perceived-latency timeout:** a slow render is ABANDONED after the deadline
///      and mapped to `.renderError("Render timed out.")`, so that the UI is freed. The
///      Swift engine stops soon after. The prebuilt renderer cannot be interrupted; it
///      runs to its end in the background, and its result is dropped.
public enum MermaidRenderGuard {

    /// Source-size cap in bytes (256 KB), matching the FFI default
    /// (`DEFAULT_MAX_SOURCE_BYTES`). Checking here avoids even copying an oversized
    /// source for the prebuilt renderer.
    public static let maxSourceBytes = 262_144

    /// Default perceived-latency deadline. Simulators are slower, so they get a
    /// more generous budget than a device.
    public static var defaultTimeoutSeconds: Double {
        #if targetEnvironment(simulator)
        return 5.0
        #else
        return 2.0
        #endif
    }

    /// Render `code` with all three DoS layers applied. Runs the renderer off the
    /// calling actor and races it against the deadline. Cancelling the calling task
    /// stops the render like the deadline does.
    public static func render(
        code: String,
        format: MermaidDisplayFormat,
        options: MermaidRenderOptions? = nil,
        timeoutSeconds: Double = defaultTimeoutSeconds
    ) async -> MermaidRenderResult {
        // Layer 1: source-size cap (nothing runs when exceeded).
        guard code.utf8.count <= maxSourceBytes else {
            return .renderError(message: "Diagram source too large (max 256 KB).")
        }

        // Cache hit avoids running a renderer entirely (PR7 / MF-5).
        let key = MermaidCacheKey(source: code, options: options, format: format)
        if let cached = MermaidRenderCache.shared.get(key) {
            return cached
        }

        // Layers 2 + 3: off-actor render (node cap inside) raced against the
        // perceived-latency deadline. A nil outcome means the deadline elapsed or
        // the task was cancelled first (detected structurally — no string match).
        let outcome = await withDeadline(seconds: timeoutSeconds) {
            await detachedValue {
                MermaidNativeRenderer.render(code: code, format: format, options: options)
            }
        }

        guard case let result?? = outcome else {
            // Transient: surface it but NEVER cache it, so a one-off slow or
            // abandoned render cannot make a diagram permanently fail for the session.
            return .renderError(message: "Render timed out.")
        }
        MermaidRenderCache.shared.set(key, result)
        return result
    }

    /// The value of `work`, which blocks its thread and so runs away from the calling
    /// actor.
    ///
    /// When the calling task is cancelled, this gives `nil` at once, without waiting for
    /// `work`, and cancels the task that `work` runs in. A value that `work` returns
    /// after that is dropped, because it can tell of nothing but the cancellation.
    static func detachedValue<T: Sendable>(_ work: @escaping @Sendable () -> T) async -> T? {
        let values = AsyncStream<T> { continuation in
            let task = Task.detached(priority: .userInitiated) {
                let value = work()
                if !Task.isCancelled { continuation.yield(value) }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
        for await value in values { return value }
        return nil
    }

    /// Synchronous cache lookup (nothing is rendered). The view uses this to seed its state
    /// so a repeat of the same source+inputs displays with NO placeholder
    /// transition (T12 sync cache-hit).
    public static func cachedResult(
        code: String,
        format: MermaidDisplayFormat,
        options: MermaidRenderOptions?
    ) -> MermaidRenderResult? {
        MermaidRenderCache.shared.get(MermaidCacheKey(source: code, options: options, format: format))
    }

    /// Run `operation`, returning its value if it finishes within `seconds`,
    /// else `nil` (the deadline elapsed first). The losing child is cancelled and
    /// awaited, so `operation` has to return soon after it is cancelled; see
    /// `detachedValue`. A non-finite or non-positive `seconds` is treated as "no
    /// deadline" (operation always wins).
    static func withDeadline<T: Sendable>(
        seconds: Double,
        operation: @escaping @Sendable () async -> T
    ) async -> T? {
        // Clamp: a public caller could pass .infinity/.nan/negative; UInt64(.nan)
        // / UInt64(.infinity) would trap. Non-finite, ≤0, OR sub-millisecond
        // (a degenerate deadline that would round to a 0-ns sleep and spuriously
        // "time out" before the operation ever runs) ⇒ effectively unbounded.
        // There is no legitimate sub-ms render deadline (renders take ms+).
        let nanos: UInt64 = seconds.isFinite && seconds >= 0.001
            ? UInt64(min(seconds, 86_400) * 1_000_000_000)
            : UInt64.max
        return await withTaskGroup(of: T?.self) { group in
            group.addTask { await operation() }
            group.addTask {
                try? await Task.sleep(nanoseconds: nanos)
                return nil
            }
            defer { group.cancelAll() }
            // Element type is `T?`, so `group.next()` is `T??`. Unwrapping one
            // layer: operation-wins → .some(.some(v)) → returns v; sleep-wins →
            // .some(.none) → returns nil (= timeout); empty (impossible w/ 2
            // tasks) → .none → returns nil.
            if let next = await group.next() {
                return next
            }
            return nil
        }
    }

    /// Convenience: `operation`'s value, or `onTimeout()` if the deadline elapses.
    static func withTimeout<T: Sendable>(
        seconds: Double,
        operation: @escaping @Sendable () async -> T,
        onTimeout: @Sendable () -> T
    ) async -> T {
        await withDeadline(seconds: seconds, operation: operation) ?? onTimeout()
    }
}
