// MermaidCache.swift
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
import os

/// Cache key for a native render: the source, the resolved options and the format.
///
/// The options hold concrete RGBA values, NOT an adaptive `Color` or a
/// `ColorScheme`. A scheme change therefore changes the resolved RGBA and so
/// produces a cache miss.
///
/// The options are stored whole, so an option added later is part of the key
/// without a change here. That includes `timeoutMilliseconds`, which no renderer
/// reads yet: an option that does not affect the result costs a second render at
/// most, while a missing one returns the result of a different render.
public struct MermaidCacheKey: Hashable, Sendable {
    public let source: String
    public let format: MermaidDisplayFormat
    let options: MermaidRenderOptions

    public var backgroundRGBA: UInt32 { options.backgroundRGBA }
    public var foregroundRGBA: UInt32 { options.foregroundRGBA }
    public var accentRGBA: UInt32 { options.accentRGBA }
    public var colorOverrideMask: UInt32 { options.colorOverrideMask.rawValue }
    public var baseTheme: Int32 { options.baseTheme.rawValue }
    public var nodeSpacing: Float { options.nodeSpacing }
    public var rankSpacing: Float { options.rankSpacing }

    /// Build a key from the source, the resolved options, and the format. Without
    /// options the key is that of the default options, which the renderer then uses.
    public init(source: String, options: MermaidRenderOptions?, format: MermaidDisplayFormat) {
        self.source = source
        self.format = format
        self.options = options ?? MermaidRenderOptions()
    }
}

/// A bounded LRU cache of native render results (PRD §4.7 / PR7).
///
/// Caches the `MermaidRenderResult` so a repeat of the same source+inputs avoids
/// re-running the Rust renderer (the FFI-level cache — MF-5). A manual LRU is
/// used, NOT `NSCache`, for deterministic, testable eviction. Thread-safe behind
/// an `OSAllocatedUnfairLock`.
public final class MermaidRenderCache: @unchecked Sendable {

    /// Process-wide cache consulted by the render guard.
    public static let shared = MermaidRenderCache()

    private struct State {
        var entries: [MermaidCacheKey: MermaidRenderResult] = [:]
        var order: [MermaidCacheKey] = [] // least-recently-used first
    }

    private let maxEntries: Int
    private let state: OSAllocatedUnfairLock<State>

    // Internal: render calls use the `shared` singleton. A standalone instance
    // (constructed and then discarded) would never be consulted, so the
    // initializer is not public. Tests construct isolated caches via @testable.
    init(maxEntries: Int = 32) {
        self.maxEntries = max(1, maxEntries)
        self.state = OSAllocatedUnfairLock(initialState: State())
    }

    /// Return the cached result for `key`, marking it most-recently-used.
    public func get(_ key: MermaidCacheKey) -> MermaidRenderResult? {
        state.withLock { state in
            guard let value = state.entries[key] else { return nil }
            touch(&state, key)
            return value
        }
    }

    /// Store `value` for `key`, evicting the least-recently-used entry when full.
    public func set(_ key: MermaidCacheKey, _ value: MermaidRenderResult) {
        state.withLock { state in
            if state.entries[key] == nil {
                while state.entries.count >= maxEntries, let oldest = state.order.first {
                    state.order.removeFirst()
                    state.entries.removeValue(forKey: oldest)
                }
            }
            state.entries[key] = value
            touch(&state, key)
        }
    }

    /// Current entry count (for tests/introspection).
    public var count: Int {
        state.withLock { $0.entries.count }
    }

    /// Empty the cache.
    public func removeAll() {
        state.withLock { $0 = State() }
    }

    private func touch(_ state: inout State, _ key: MermaidCacheKey) {
        state.order.removeAll { $0 == key }
        state.order.append(key)
    }
}
