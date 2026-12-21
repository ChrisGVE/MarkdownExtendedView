// ThemeMapper.swift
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

import MarkdownExtendedView
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif
#if canImport(AppKit)
import AppKit
#endif

/// Pure mapping from `MarkdownTheme` + `ColorScheme` to render options.
///
/// Resolves the theme's three primary slots — background / foreground / accent —
/// to concrete `0xRRGGBBAA` for the given scheme. The base theme is `.modern`, and
/// every other diagram colour keeps the value it has there. `Color.clear`
/// (0x00000000) with its mask bit set is a legal override, not an alpha sentinel.
public enum ThemeMapper {

    /// Build the render options for `theme` resolved against `colorScheme`.
    public static func options(
        for theme: MarkdownTheme,
        colorScheme: ColorScheme
    ) -> MermaidRenderOptions {
        // The fields left out stay 0, so the renderer applies its defaults
        // (spacing, aspect, 256 KB source cap, 5000-node cap, no timeout).
        MermaidRenderOptions(
            baseTheme: .modern,
            colorOverrideMask: [.background, .foreground, .accent],
            backgroundRGBA: rgba(theme.codeBackgroundColor, colorScheme),
            foregroundRGBA: rgba(theme.textColor, colorScheme),
            accentRGBA: rgba(theme.linkColor, colorScheme)
        )
    }

    /// Pack an 8-bit-per-channel color as `0xRRGGBBAA`.
    static func pack(r: UInt8, g: UInt8, b: UInt8, a: UInt8) -> UInt32 {
        (UInt32(r) << 24) | (UInt32(g) << 16) | (UInt32(b) << 8) | UInt32(a)
    }

    /// Resolve a SwiftUI `Color` to `0xRRGGBBAA` for the given scheme. Adaptive
    /// colors (`.primary`, `.accentColor`, `Color(light:dark:)`) resolve to the
    /// scheme-appropriate concrete value.
    static func rgba(_ color: Color, _ scheme: ColorScheme) -> UInt32 {
        let c = components(color, scheme)
        return pack(
            r: channel(c.r), g: channel(c.g), b: channel(c.b), a: channel(c.a)
        )
    }

    /// Clamp a 0...1 component to a 0...255 byte.
    private static func channel(_ v: CGFloat) -> UInt8 {
        UInt8(max(0, min(1, v)) * 255 + 0.5)
    }

    // MARK: - Platform color resolution

    private typealias RGBA = (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat)

    #if canImport(UIKit)
    private static func components(_ color: Color, _ scheme: ColorScheme) -> RGBA {
        let traits = UITraitCollection(userInterfaceStyle: scheme == .dark ? .dark : .light)
        let resolved = UIColor(color).resolvedColor(with: traits)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard resolved.getRed(&r, green: &g, blue: &b, alpha: &a) else {
            // Non-RGB color space (e.g. monochrome): convert via sRGB.
            var w: CGFloat = 0, wa: CGFloat = 0
            if resolved.getWhite(&w, alpha: &wa) { return (w, w, w, wa) }
            return (0, 0, 0, 1)
        }
        return (r, g, b, a)
    }
    #elseif canImport(AppKit)
    private static func components(_ color: Color, _ scheme: ColorScheme) -> RGBA {
        // macOS 14+: resolve the dynamic NSColor under the requested appearance
        // (accurate per-scheme). macOS 13: resolve under the ambient appearance
        // — no deprecated `NSAppearance.current` is referenced, keeping the
        // build warning-free at the floor.
        if #available(macOS 14.0, *),
           let appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua) {
            var out: RGBA = (0, 0, 0, 1)
            appearance.performAsCurrentDrawingAppearance {
                out = resolveSRGB(NSColor(color))
            }
            return out
        }
        return resolveSRGB(NSColor(color))
    }

    private static func resolveSRGB(_ color: NSColor) -> RGBA {
        if let c = color.usingColorSpace(.sRGB) {
            return (c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent)
        }
        // sRGB conversion can fail for pattern/catalog colors. Reading
        // `redComponent` on a non-RGB NSColor raises an exception, so convert to
        // a grayscale space first (which cannot raise on the resulting gray
        // color) and read its white component; default to opaque black if even
        // the grayscale conversion fails.
        if let gray = color.usingColorSpace(.genericGray) {
            var w: CGFloat = 0, a: CGFloat = 1
            gray.getWhite(&w, alpha: &a)
            return (w, w, w, a)
        }
        return (0, 0, 0, 1)
    }
    #else
    private static func components(_ color: Color, _ scheme: ColorScheme) -> RGBA {
        (0, 0, 0, 1)
    }
    #endif
}
