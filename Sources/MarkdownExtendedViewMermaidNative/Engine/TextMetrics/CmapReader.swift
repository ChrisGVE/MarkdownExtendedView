// CmapReader.swift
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

/// Maps characters to glyphs through the `cmap` table of a TrueType font.
///
/// The table lists subtables, one per platform and encoding, each in one of
/// several formats. The embedded font has two entries, and both point to the same
/// subtable of format 4 with 15 segments, none of which uses the glyph array:
///
///     platform 0 (Unicode), encoding 3 (BMP)       format 4
///     platform 3 (Windows), encoding 1 (BMP)       format 4
///
/// Format 4 is therefore the only one read here. Subtables of another format or
/// for another encoding than Unicode are skipped, and a table without any usable
/// subtable is an error.
struct CmapReader: Sendable {
    private let subtables: [SegmentMapping]

    init(table: BigEndianBytes) throws {
        guard let count = table.uint16(at: 2) else {
            throw FontError.malformedTable("cmap")
        }
        var subtables: [SegmentMapping] = []
        for index in 0..<Int(count) {
            let record = 4 + index * 8
            guard let platform = table.uint16(at: record),
                  let encoding = table.uint16(at: record + 2),
                  let offset = table.uint32(at: record + 4)
            else { throw FontError.malformedTable("cmap") }

            guard Self.isUnicode(platform: platform, encoding: encoding),
                  let data = table.slice(from: Int(offset)),
                  data.uint16(at: 0) == SegmentMapping.format
            else { continue }
            subtables.append(try SegmentMapping(subtable: data))
        }
        guard !subtables.isEmpty else { throw FontError.noUnicodeCharacterMap }
        self.subtables = subtables
    }

    /// The glyph of `scalar`, or `nil` when the font has none.
    func glyphIndex(of scalar: Unicode.Scalar) -> UInt16? {
        for subtable in subtables {
            if let glyph = subtable.glyphIndex(of: scalar.value) {
                return glyph
            }
        }
        return nil
    }

    /// Windows encoding 1 is the Unicode BMP. Encoding 10, all of Unicode, only
    /// goes with formats that are not read here.
    private static func isUnicode(platform: UInt16, encoding: UInt16) -> Bool {
        platform == 0 || (platform == 3 && encoding == 1)
    }
}

/// A `cmap` subtable of format 4: runs of consecutive code points of the BMP.
///
/// Each run maps to glyphs by adding a number to the code point or, when its
/// range offset is not zero, through an array of glyph numbers.
private struct SegmentMapping: Sendable {
    static let format: UInt16 = 4

    private let endCodes: [UInt16]
    private let startCodes: [UInt16]
    private let deltas: [UInt16]
    private let rangeOffsets: [UInt16]
    private let rangeOffsetsPosition: Int
    private let data: BigEndianBytes

    init(subtable data: BigEndianBytes) throws {
        guard let doubledCount = data.uint16(at: 6), doubledCount >= 2 else {
            throw FontError.malformedTable("cmap")
        }
        let count = Int(doubledCount / 2)
        let size = count * 2
        // The end codes follow a header of 14 bytes, and 2 unused bytes follow them.
        guard let endCodes = data.uint16Array(at: 14, count: count),
              let startCodes = data.uint16Array(at: 16 + size, count: count),
              let deltas = data.uint16Array(at: 16 + 2 * size, count: count),
              let rangeOffsets = data.uint16Array(at: 16 + 3 * size, count: count)
        else { throw FontError.malformedTable("cmap") }
        self.endCodes = endCodes
        self.startCodes = startCodes
        self.deltas = deltas
        self.rangeOffsets = rangeOffsets
        self.rangeOffsetsPosition = 16 + 3 * size
        self.data = data
    }

    func glyphIndex(of codePoint: UInt32) -> UInt16? {
        guard let code = UInt16(exactly: codePoint) else { return nil }
        // The runs are sorted: find the first one that ends at or after the code.
        var low = 0
        var high = endCodes.count
        while high > low {
            let middle = (low + high) / 2
            if endCodes[middle] < code {
                low = middle + 1
            } else if startCodes[middle] > code {
                high = middle
            } else {
                return glyphIndex(of: code, inSegment: middle)
            }
        }
        return nil
    }

    private func glyphIndex(of code: UInt16, inSegment segment: Int) -> UInt16? {
        let rangeOffset = rangeOffsets[segment]
        if rangeOffset == 0 {
            return code &+ deltas[segment]
        }
        // Some malformed fonts have this value, which is invalid, in the last run.
        if rangeOffset == 0xFFFF {
            return nil
        }
        // The offset counts from the place where the offset itself is stored.
        guard let distance = UInt16(exactly: (UInt32(code) - UInt32(startCodes[segment])) * 2) else {
            return nil
        }
        let position = UInt16(truncatingIfNeeded: rangeOffsetsPosition + segment * 2)
            &+ distance &+ rangeOffset
        guard let glyph = data.uint16(at: Int(position)), glyph != 0 else { return nil }
        // The Rust renderer adds in signed numbers and refuses a negative result.
        return UInt16(exactly: Int16(bitPattern: glyph &+ deltas[segment]))
    }
}
