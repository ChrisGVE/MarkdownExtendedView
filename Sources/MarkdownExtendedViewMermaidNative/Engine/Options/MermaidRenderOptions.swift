// MermaidRenderOptions.swift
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

/// The inputs of a render besides the source: starting theme, colour overrides,
/// spacing and safety bounds.
///
/// A numeric field left at 0 selects the renderer's own default.
public struct MermaidRenderOptions: Hashable, Sendable {

    /// The palette a render starts from.
    public enum BaseTheme: Int32, Sendable {
        case modern = 0
        case mermaidDefault = 1
    }

    /// The colours that replace those of the base theme.
    ///
    /// An override is marked here rather than by a non-zero colour, because fully
    /// transparent black, `0x00000000`, is a legal override.
    public struct ColorOverrideMask: OptionSet, Hashable, Sendable {
        public let rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        /// The diagram background.
        public static let background = ColorOverrideMask(rawValue: 1 << 0)
        /// Text and lines.
        public static let foreground = ColorOverrideMask(rawValue: 1 << 1)
        /// The primary colour.
        public static let accent = ColorOverrideMask(rawValue: 1 << 2)
    }

    public var baseTheme: BaseTheme
    public var colorOverrideMask: ColorOverrideMask
    /// `0xRRGGBBAA`, used when the mask contains `.background`.
    public var backgroundRGBA: UInt32
    /// `0xRRGGBBAA`, used when the mask contains `.foreground`.
    public var foregroundRGBA: UInt32
    /// `0xRRGGBBAA`, used when the mask contains `.accent`.
    public var accentRGBA: UInt32
    public var nodeSpacing: Float
    public var rankSpacing: Float
    /// Width part of the aspect ratio to aim for. Used only with the height part.
    public var preferredAspectWidth: Float
    /// Height part of the aspect ratio to aim for. Used only with the width part.
    public var preferredAspectHeight: Float
    /// Longest accepted source, in UTF-8 bytes.
    public var maxSourceBytes: UInt32
    /// Most nodes a diagram may have.
    public var maxNodes: UInt32
    /// Reserved. The deadline of a render is set by `MermaidRenderGuard`.
    public var timeoutMilliseconds: UInt32

    public init(
        baseTheme: BaseTheme = .modern,
        colorOverrideMask: ColorOverrideMask = [],
        backgroundRGBA: UInt32 = 0,
        foregroundRGBA: UInt32 = 0,
        accentRGBA: UInt32 = 0,
        nodeSpacing: Float = 0,
        rankSpacing: Float = 0,
        preferredAspectWidth: Float = 0,
        preferredAspectHeight: Float = 0,
        maxSourceBytes: UInt32 = 0,
        maxNodes: UInt32 = 0,
        timeoutMilliseconds: UInt32 = 0
    ) {
        self.baseTheme = baseTheme
        self.colorOverrideMask = colorOverrideMask
        self.backgroundRGBA = backgroundRGBA
        self.foregroundRGBA = foregroundRGBA
        self.accentRGBA = accentRGBA
        self.nodeSpacing = nodeSpacing
        self.rankSpacing = rankSpacing
        self.preferredAspectWidth = preferredAspectWidth
        self.preferredAspectHeight = preferredAspectHeight
        self.maxSourceBytes = maxSourceBytes
        self.maxNodes = maxNodes
        self.timeoutMilliseconds = timeoutMilliseconds
    }
}
