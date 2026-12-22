// GlyphAdvances.swift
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

/// Reads glyph numbers and advance widths from a TrueType font.
///
/// Only the tables that text measurement needs are read: `head` for the size of
/// the em square, `cmap` for the glyph of a character, and `hhea`, `maxp` and
/// `hmtx` for the advance widths. `FontFace` is the only user; everything else
/// measures text through `TextMeasurer`, which keeps the results.
struct GlyphAdvances: Sendable {
    /// Font units in one em.
    let unitsPerEm: UInt16

    private let characterMap: CmapReader
    /// Advance widths; the last one also applies to all later glyphs.
    private let advances: [UInt16]
    private let glyphCount: UInt16

    init(font: [UInt8]) throws {
        let font = BigEndianBytes(font)
        unitsPerEm = try Self.unitsPerEm(head: Self.table("head", of: font))
        glyphCount = try Self.glyphCount(maxp: Self.table("maxp", of: font))
        advances = try Self.advances(
            hmtx: Self.table("hmtx", of: font),
            hhea: Self.table("hhea", of: font)
        )
        characterMap = try CmapReader(table: Self.table("cmap", of: font))
    }

    /// The glyph of `scalar`, or `nil` when the font has none.
    func glyphIndex(of scalar: Unicode.Scalar) -> UInt16? {
        characterMap.glyphIndex(of: scalar)
    }

    /// The advance width of `glyph` in font units, or `nil` when the font has no
    /// such glyph.
    func advance(ofGlyph glyph: UInt16) -> UInt16? {
        guard Int(glyph) < max(Int(glyphCount), advances.count) else { return nil }
        return Int(glyph) < advances.count ? advances[Int(glyph)] : advances.last
    }
}

// MARK: - Tables

extension GlyphAdvances {

    /// The table named `tag`, found through the directory at the start of the font.
    private static func table(_ tag: String, of font: BigEndianBytes) throws -> BigEndianBytes {
        guard font.uint32(at: 0) == 0x0001_0000, let count = font.uint16(at: 4) else {
            throw FontError.notTrueType
        }
        let wanted = tag.utf8.reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        for index in 0..<Int(count) {
            let record = 12 + index * 16
            guard font.uint32(at: record) == wanted else { continue }
            guard let offset = font.uint32(at: record + 8),
                  let length = font.uint32(at: record + 12),
                  let table = font.slice(from: Int(offset), length: Int(length))
            else { throw FontError.malformedTable(tag) }
            return table
        }
        throw FontError.missingTable(tag)
    }

    private static func unitsPerEm(head: BigEndianBytes) throws -> UInt16 {
        guard head.count >= 54,
              let units = head.uint16(at: 18),
              (16...16384).contains(units)
        else { throw FontError.malformedTable("head") }
        return units
    }

    private static func glyphCount(maxp: BigEndianBytes) throws -> UInt16 {
        guard let version = maxp.uint32(at: 0),
              version == 0x0000_5000 || version == 0x0001_0000,
              let count = maxp.uint16(at: 4),
              count > 0
        else { throw FontError.malformedTable("maxp") }
        return count
    }

    private static func advances(hmtx: BigEndianBytes, hhea: BigEndianBytes) throws -> [UInt16] {
        guard hhea.count >= 36, let count = hhea.uint16(at: 34) else {
            throw FontError.malformedTable("hhea")
        }
        // Each record is an advance width followed by a side bearing.
        guard count > 0, let values = hmtx.uint16Array(at: 0, count: Int(count) * 2) else {
            throw FontError.malformedTable("hmtx")
        }
        return stride(from: 0, to: values.count, by: 2).map { values[$0] }
    }
}
