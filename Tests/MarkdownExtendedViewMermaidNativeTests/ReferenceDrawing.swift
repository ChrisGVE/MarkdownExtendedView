// ReferenceDrawing.swift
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
import CoreText
import Foundation
@testable import MarkdownExtendedViewMermaidNative

/// Draws the expected picture with Core Graphics and Core Text alone.
///
/// A picture made by SVGView shows only that two pieces of markup look alike. This one
/// is independent of any SVG code. Its coordinates are those of SVG: `y` grows
/// downwards.
struct ReferenceDrawing {
    /// Where a text begins, relative to the whole pixel before its place.
    ///
    /// SwiftUI moves the baseline of a text to a whole pixel, and also its left edge
    /// when it is centred or aligned at its end. The expected picture has to do the same.
    struct TextOffset {
        /// Without a value, the text begins exactly at its place.
        var x: CGFloat?
        var y: CGFloat = 0

        static let all = [nil, 0, 1].flatMap { x in [0, 1].map { TextOffset(x: x, y: $0) } }
    }

    let context: CGContext
    private let textOffset: TextOffset

    /// A white picture of `width` by `height` units with `scale` pixels to a unit, on
    /// which `body` draws.
    static func png(
        width: Int = 160, height: Int = 120, scale: Int = 1, textOffset: TextOffset = TextOffset(),
        _ body: (ReferenceDrawing) throws -> Void
    ) throws -> Data {
        guard
            let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil, width: width * scale, height: height * scale,
                bitsPerComponent: 8, bytesPerRow: width * scale * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        else { throw SVGRasterizer.Failure.noImage }
        context.setFillColor(Self.color(0xffffff))
        context.fill(CGRect(x: 0, y: 0, width: width * scale, height: height * scale))
        context.translateBy(x: 0, y: CGFloat(height * scale))
        context.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
        try body(ReferenceDrawing(context: context, textOffset: textOffset))
        guard let image = context.makeImage() else { throw SVGRasterizer.Failure.noImage }
        return try SVGRasterizer.encode(image)
    }

    static func color(_ hex: Int, opacity: CGFloat = 1) -> CGColor {
        func channel(_ shift: Int) -> CGFloat { CGFloat(hex >> shift & 0xff) / 255 }
        return CGColor(srgbRed: channel(16), green: channel(8), blue: channel(0), alpha: opacity)
    }

    func fill(_ rect: CGRect, _ color: CGColor) {
        context.setFillColor(color)
        context.fill(rect)
    }

    func line(_ points: [CGPoint], width: CGFloat, _ color: CGColor, dashes: [CGFloat] = []) {
        context.setStrokeColor(color)
        context.setLineWidth(width)
        context.setLineDash(phase: 0, lengths: dashes)
        context.addLines(between: points)
        context.strokePath()
    }

    /// `text` with its baseline at `y`. `alignment` is the share of its width that is
    /// left of `x`.
    func text(_ text: String, x: CGFloat, y: CGFloat, font: String, size: CGFloat, alignment: CGFloat = 0) {
        let line = Self.line(text, font: font, size: size)
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.saveGState()
        context.textMatrix = .identity
        let left = x - width * alignment
        context.translateBy(
            x: textOffset.x.map { left.rounded(.down) + $0 } ?? left, y: y.rounded(.down) + textOffset.y
        )
        context.scaleBy(x: 1, y: -1)
        context.textPosition = .zero
        CTLineDraw(line, context)
        context.restoreGState()
    }

    static func width(of text: String, font: String, size: CGFloat) -> CGFloat {
        CTLineGetTypographicBounds(line(text, font: font, size: size), nil, nil, nil)
    }

    private static func line(_ text: String, font: String, size: CGFloat) -> CTLine {
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName(font as CFString, size, nil),
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color(0),
        ]
        return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    }
}
