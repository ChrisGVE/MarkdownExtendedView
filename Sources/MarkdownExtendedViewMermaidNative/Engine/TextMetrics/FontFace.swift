// FontFace.swift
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

/// The embedded font, with the glyphs and advance widths already looked up.
///
/// A diagram measures the same few characters thousands of times, so the widths
/// of ASCII are read once at creation and all others are kept after first use.
///
/// Not safe for concurrent use: `TextMeasurer` owns the only instance and guards it
/// with a lock.
final class FontFace {
    private let font: GlyphAdvances
    /// Advance width of each ASCII character, 0 for those without a glyph.
    private let asciiAdvances: [UInt16]
    /// Glyph of each character met so far; a stored `nil` marks a missing glyph.
    private var glyphs: [Unicode.Scalar: UInt16?] = [:]
    private var advances: [UInt16: UInt16] = [:]

    init(font bytes: [UInt8]) throws {
        let font = try GlyphAdvances(font: bytes)
        self.font = font
        asciiAdvances = (UInt8(0)..<128).map { byte in
            font.glyphIndex(of: Unicode.Scalar(byte)).flatMap(font.advance(ofGlyph:)) ?? 0
        }
    }

    /// The width of `text` at `fontSize`, on one line. Line feeds have no width.
    ///
    /// The sum is made in `Float` and in the order of the text: any other way
    /// changes the last bits, and with them the layout.
    func width(of text: String, fontSize: Float) -> Float {
        UnicodeWidth.isASCII(text)
            ? asciiWidth(of: text, fontSize: fontSize)
            : unicodeWidth(of: Array(text.unicodeScalars), fontSize: fontSize)
    }

    private func asciiWidth(of text: String, fontSize: Float) -> Float {
        let scale = fontSize / Float(font.unitsPerEm)
        let fallback = Self.missingGlyphWidth(fontSize: fontSize)
        var width: Float = 0
        for byte in text.utf8 where byte != UInt8(ascii: "\n") {
            let advance = asciiAdvances[Int(byte)]
            width += advance == 0 ? fallback : Float(advance) * scale
        }
        return Float.maximum(width, 0)
    }

    /// Pictures, and ideographs without a glyph, count one em: the system draws
    /// them with another font at about that width.
    private func unicodeWidth(of scalars: [Unicode.Scalar], fontSize: Float) -> Float {
        let scale = fontSize / Float(font.unitsPerEm)
        var width: Float = 0
        var index = 0
        while index < scalars.count {
            let scalar = scalars[index]
            if scalar == "\n" {
                index += 1
                continue
            }
            if let cluster = UnicodeWidth.cluster(in: scalars, at: index) {
                width += cluster.width == .wide ? fontSize : 0
                index = cluster.end
                continue
            }
            if let glyph = glyph(of: scalar) {
                width += Float(advance(ofGlyph: glyph)) * scale
            } else if UnicodeWidth.isCJKWide(scalar) {
                width += fontSize
            } else {
                width += Self.missingGlyphWidth(fontSize: fontSize)
            }
            index += 1
        }
        return Float.maximum(width, 0)
    }

    /// The width given to a character that the font lacks.
    private static func missingGlyphWidth(fontSize: Float) -> Float {
        fontSize * 0.56
    }

    private func glyph(of scalar: Unicode.Scalar) -> UInt16? {
        if let known = glyphs[scalar] {
            return known
        }
        let glyph = font.glyphIndex(of: scalar)
        // Assigning `nil` through the subscript would remove the entry instead.
        glyphs.updateValue(glyph, forKey: scalar)
        return glyph
    }

    private func advance(ofGlyph glyph: UInt16) -> UInt16 {
        if let known = advances[glyph] {
            return known
        }
        let advance = font.advance(ofGlyph: glyph) ?? 0
        advances[glyph] = advance
        return advance
    }
}
