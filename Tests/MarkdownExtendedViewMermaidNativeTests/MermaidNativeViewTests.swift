// MermaidNativeViewTests.swift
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

#if canImport(AppKit)
import AppKit
import MarkdownExtendedView
import SwiftUI
import XCTest

@testable import MarkdownExtendedViewMermaidNative

@MainActor
final class MermaidNativeViewTests: XCTestCase {
    private let source = "flowchart LR\nView --> Theme"

    private func theme(textColor: Color) -> MarkdownTheme {
        var theme = MarkdownTheme()
        theme.textColor = textColor
        return theme
    }

    /// Whether the diagram is drawn in the colours of `theme` before the time is up.
    private func isDrawn(in theme: MarkdownTheme) async -> Bool {
        let options = ThemeMapper.options(for: theme, colorScheme: .light)
        for _ in 0..<400 {
            let result = MermaidRenderGuard.cachedResult(code: source, format: .vectorSVG, options: options)
            if result != nil { return true }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return false
    }

    /// The appearance stays the same, so only the theme can tell that the picture is out of
    /// date.
    func testNewThemeDrawsTheDiagramAgain() async {
        func view(_ theme: MarkdownTheme) -> some View {
            MermaidNativeView(code: source, theme: theme).environment(\.colorScheme, .light)
        }
        let red = theme(textColor: Color(red: 1, green: 0, blue: 0))
        let blue = theme(textColor: Color(red: 0, green: 0, blue: 1))
        let host = NSHostingView(rootView: view(red))
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.borderless],
            backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        let isFirstDrawn = await isDrawn(in: red)
        XCTAssertTrue(isFirstDrawn)

        host.rootView = view(blue)
        host.layoutSubtreeIfNeeded()
        let isSecondDrawn = await isDrawn(in: blue)
        XCTAssertTrue(isSecondDrawn)
        window.close()
    }
}
#endif
