// SVGDisplayDocument.swift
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
import CoreGraphics
import Foundation
import SVGView
import os

/// A cleaned SVG document, read and ready to be shown by SVGView.
///
/// Reading a large diagram takes too long for the main thread, so it is done once and
/// before the view needs it. The nodes are never changed afterwards, which makes it
/// safe to hand them to another thread.
struct SVGDisplayDocument: @unchecked Sendable {
    let node: SVGNode
    /// Width divided by height, when the document states its size.
    let aspectRatio: CGFloat?

    /// Clean and read `svg`. Nil when nothing in it can be shown.
    init?(svg: String) {
        Self.prepareReader
        guard let tree = SVGSanitizer.tree(of: svg), let node = SVGParser.parse(xml: tree) else { return nil }
        self.node = node
        aspectRatio = SVGSizing.intrinsicSize(fromAttributes: tree.attributes)?.aspectRatio
    }

    /// SVGView creates shared regular expressions on first use, without a lock. Using
    /// them once here makes it safe to read several documents at the same time.
    private static let prepareReader: Void = {
        _ = SVGParser.parse(string: """
            <svg xmlns="http://www.w3.org/2000/svg" width="1px" height="1px"><mask id="m"/>\
            <g transform="translate(1 1)" mask="url(#m)"><text font-size="1px">a</text></g></svg>
            """)
    }()
}

/// Holds the documents shown last, so that a diagram that comes back into view appears
/// at once.
final class SVGDisplayCache: Sendable {
    static let shared = SVGDisplayCache()

    private let documents = OSAllocatedUnfairLock(
        initialState: LeastRecentlyUsedStore<MermaidCacheKey, SVGDisplayDocument>(capacity: 32)
    )

    func document(for key: MermaidCacheKey) -> SVGDisplayDocument? {
        documents.withLock { $0.value(for: key) }
    }

    /// Read `svg` off the calling actor and hold the document under `key`. Nil when
    /// nothing in it can be shown, when it takes longer than `timeoutSeconds`, and when
    /// the calling task is cancelled.
    ///
    /// Reading cannot be interrupted. When nobody waits for it any more, it goes on to
    /// its end in the background, and the document is dropped. `read` is there for tests.
    func load(
        _ svg: String,
        for key: MermaidCacheKey,
        timeoutSeconds: Double = MermaidRenderGuard.defaultTimeoutSeconds,
        read: @escaping @Sendable (String) -> SVGDisplayDocument? = { SVGDisplayDocument(svg: $0) }
    ) async -> SVGDisplayDocument? {
        let loaded = await MermaidRenderGuard.withDeadline(seconds: timeoutSeconds) {
            await MermaidRenderGuard.detachedValue { read(svg) }
        }
        guard case let document??? = loaded else { return nil }
        documents.withLock { $0.store(document, for: key) }
        return document
    }
}
