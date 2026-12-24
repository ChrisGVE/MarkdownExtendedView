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
    // `==` is synthesized, so it covers every stored property. It compares them in
    // this order, which leaves the full text of the source for last.

    /// Hash of `source`. Computed once, because a source can be hundreds of
    /// kilobytes long and the cache hashes its keys while it holds a lock.
    private let sourceHash: Int
    public let format: MermaidDisplayFormat
    let options: MermaidRenderOptions
    public let source: String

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
        self.init(source: source, options: options, format: format, sourceHash: source.hashValue)
    }

    /// Build a key with a given source hash, which must be the same for equal
    /// sources. Lets a test give two sources the same hash.
    init(source: String, options: MermaidRenderOptions?, format: MermaidDisplayFormat, sourceHash: Int) {
        self.sourceHash = sourceHash
        self.format = format
        self.options = options ?? MermaidRenderOptions()
        self.source = source
    }

    /// Hashes everything but the text of the source, for which `sourceHash` stands
    /// in. The cost does not depend on the length of the source.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(sourceHash)
        hasher.combine(format)
        hasher.combine(options)
    }
}

/// A bounded store that drops its least recently used entry when it is full.
///
/// Lookup, insertion and eviction take constant time. The entries form a list in
/// order of use, linked by their positions in an array instead of by references.
/// The list therefore holds no reference cycle, and it is freed in a loop, not by
/// recursion along the links.
struct LeastRecentlyUsedStore<Key: Hashable, Value> {

    private struct Entry {
        var key: Key
        var value: Value
        var older: Int?
        var newer: Int?
    }

    private let capacity: Int
    private var entries: [Entry] = []
    private var positions: [Key: Int] = [:]
    private var oldest: Int?
    private var newest: Int?

    /// - Parameter capacity: The most entries to hold. Values below 1 count as 1.
    init(capacity: Int) {
        self.capacity = max(1, capacity)
    }

    var count: Int { entries.count }

    /// The value stored for `key`, which becomes the most recently used.
    mutating func value(for key: Key) -> Value? {
        guard let position = positions[key] else { return nil }
        moveToNewest(position)
        return entries[position].value
    }

    /// Store `value` for `key`, which becomes the most recently used. Replaces the
    /// value the key had, or else evicts the least recently used entry when full.
    ///
    /// A key that is not equal to itself, such as one that holds a NaN, is not
    /// stored: no lookup could find it and no eviction could remove it.
    mutating func store(_ value: Value, for key: Key) {
        guard key == key else { return }
        if let position = positions[key] {
            entries[position].value = value
            moveToNewest(position)
        } else if entries.count >= capacity, let position = oldest {
            // The new entry takes the place of the evicted one in the array.
            positions.removeValue(forKey: entries[position].key)
            positions[key] = position
            entries[position].key = key
            entries[position].value = value
            moveToNewest(position)
        } else {
            entries.append(Entry(key: key, value: value))
            positions[key] = entries.count - 1
            linkAsNewest(entries.count - 1)
        }
    }

    private mutating func moveToNewest(_ position: Int) {
        guard position != newest else { return }
        unlink(position)
        linkAsNewest(position)
    }

    private mutating func unlink(_ position: Int) {
        let (older, newer) = (entries[position].older, entries[position].newer)
        if let older { entries[older].newer = newer } else { oldest = newer }
        if let newer { entries[newer].older = older } else { newest = older }
    }

    private mutating func linkAsNewest(_ position: Int) {
        entries[position].older = newest
        entries[position].newer = nil
        if let newest { entries[newest].newer = position } else { oldest = position }
        newest = position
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

    private typealias Store = LeastRecentlyUsedStore<MermaidCacheKey, MermaidRenderResult>

    private let maxEntries: Int
    private let state: OSAllocatedUnfairLock<Store>

    // Internal: render calls use the `shared` singleton. A standalone instance
    // (constructed and then discarded) would never be consulted, so the
    // initializer is not public. Tests construct isolated caches via @testable.
    init(maxEntries: Int = 32) {
        self.maxEntries = maxEntries
        self.state = OSAllocatedUnfairLock(initialState: Store(capacity: maxEntries))
    }

    /// Return the cached result for `key`, marking it most-recently-used.
    public func get(_ key: MermaidCacheKey) -> MermaidRenderResult? {
        state.withLock { $0.value(for: key) }
    }

    /// Store `value` for `key`, evicting the least-recently-used entry when full.
    ///
    /// A failure that may not happen again is not stored, so that the diagram gets
    /// another try.
    public func set(_ key: MermaidCacheKey, _ value: MermaidRenderResult) {
        guard !value.isTransient else { return }
        state.withLock { $0.store(value, for: key) }
    }

    /// Current entry count (for tests/introspection).
    public var count: Int {
        state.withLock { $0.count }
    }

    /// Empty the cache.
    public func removeAll() {
        state.withLock { $0 = Store(capacity: maxEntries) }
    }
}
