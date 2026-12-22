// TextMeasurer.swift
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

/// Measures text with the embedded font.
///
/// Every font family resolves to that one font, so widths are the same on every
/// platform and whatever fonts are installed. The font is loaded at the first
/// measurement and shared by all renders. Safe to use from any thread.
final class TextMeasurer: Sendable {

    /// The measurer of this process.
    static let shared = TextMeasurer()

    private enum State {
        case notLoaded
        case loaded(FontFace)
        case failed(FontError)
    }

    private let loadFont: @Sendable () throws -> [UInt8]
    /// `FontFace` changes its caches while it measures, so it never leaves the lock.
    private let state = OSAllocatedUnfairLock(uncheckedState: State.notLoaded)

    /// - Parameter loadFont: gives the bytes of the font; called at most once.
    init(loadFont: @escaping @Sendable () throws -> [UInt8] = { try EmbeddedFont.bytes() }) {
        self.loadFont = loadFont
    }

    /// Loads the font ahead of the first measurement. Does nothing the next times.
    ///
    /// Throws when the font is unusable. Measurements then give `nil`, and callers
    /// estimate widths instead, so this is the place to notice the failure.
    func prepare() throws {
        let failure = state.withLockUnchecked { state -> FontError? in
            _ = loadedFace(&state)
            if case .failed(let error) = state { return error }
            return nil
        }
        if let failure {
            throw MermaidError.internalFailure(reason: "embedded font: \(failure)")
        }
    }

    /// The width of `text` on one line, or `nil` when the font is unusable.
    ///
    /// Empty text and sizes that are not positive give 0. A tab counts as four
    /// spaces, a line feed as nothing.
    ///
    /// - Parameter fontFamily: has no effect, see the type.
    func width(of text: String, fontSize: Float, fontFamily: String) -> Float? {
        if text.isEmpty || fontSize <= 0 {
            return 0
        }
        return state.withLockUnchecked { state in
            loadedFace(&state)?.width(of: Self.expandingTabs(in: text), fontSize: fontSize)
        }
    }

    /// The mean width of the letters A to Z in both cases, or `nil` when `fontSize`
    /// is not positive or the font is unusable.
    func averageCharacterWidth(fontFamily: String, fontSize: Float) -> Float? {
        if fontSize <= 0 {
            return nil
        }
        let sample = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
        return width(of: sample, fontSize: fontSize, fontFamily: fontFamily)
            .map { $0 / Float(sample.utf8.count) }
    }

    /// The font, loaded now if it was not. Must be called with the lock held.
    private func loadedFace(_ state: inout State) -> FontFace? {
        switch state {
        case .loaded(let face):
            return face
        case .failed:
            return nil
        case .notLoaded:
            do {
                let face = try FontFace(font: loadFont())
                state = .loaded(face)
                return face
            } catch {
                state = .failed(error as? FontError ?? .undecodable)
                return nil
            }
        }
    }

    /// Works on bytes: `Character` joins a tab to a combining mark after it, and a text
    /// that grows scalar by scalar can be copied at every step.
    private static func expandingTabs(in text: String) -> String {
        guard text.utf8.contains(UInt8(ascii: "\t")) else { return text }
        var expanded: [UInt8] = []
        for byte in text.utf8 {
            if byte == UInt8(ascii: "\t") {
                expanded.append(contentsOf: "    ".utf8)
            } else {
                expanded.append(byte)
            }
        }
        return String(decoding: expanded, as: UTF8.self)
    }
}
