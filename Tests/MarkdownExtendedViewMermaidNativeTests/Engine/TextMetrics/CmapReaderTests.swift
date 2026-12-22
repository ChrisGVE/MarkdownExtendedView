// CmapReaderTests.swift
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

import XCTest

@testable import MarkdownExtendedViewMermaidNative

final class CmapReaderTests: XCTestCase {

    /// A character map whose segments take every branch of format 4: a plain
    /// difference, the glyph array, the invalid offset 0xFFFF and an offset past
    /// the end. Its first entry is for the Macintosh and must be skipped.
    private static let table: [UInt8] = [
        0x00, 0x00, 0x00, 0x02,
        0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x14,
        0x00, 0x03, 0x00, 0x01, 0x00, 0x00, 0x00, 0x14,
        // format, length, language, twice the segment count, search helpers
        0x00, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0A, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
        // end codes, padding
        0x00, 0x22, 0x00, 0x43, 0x00, 0x50, 0x00, 0x60, 0xFF, 0xFF, 0x00, 0x00,
        // start codes
        0x00, 0x20, 0x00, 0x40, 0x00, 0x50, 0x00, 0x5F, 0xFF, 0xFF,
        // differences
        0xFF, 0xE1, 0x00, 0x05, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01,
        // range offsets
        0x00, 0x00, 0x00, 0x08, 0xFF, 0xFF, 0x40, 0x00, 0x00, 0x00,
        // glyph array
        0x00, 0x07, 0x00, 0x00, 0xFF, 0xF0, 0x7F, 0xFE,
    ]

    private func glyph(_ codePoint: UInt32) throws -> UInt16? {
        let reader = try CmapReader(table: BigEndianBytes(Self.table))
        return reader.glyphIndex(of: try XCTUnwrap(Unicode.Scalar(codePoint)))
    }

    /// The glyphs are those `ttf-parser` 0.25.1 gives for the same bytes.
    func testEveryBranchOfFormat4() throws {
        let expected: [(UInt32, UInt16?)] = [
            (0x1F, nil), (0x20, 1), (0x21, 2), (0x22, 3), (0x23, nil), (0x3F, nil),
            (0x40, 12), (0x41, nil), (0x42, nil), (0x43, nil), (0x44, nil),
            (0x50, nil), (0x5F, nil), (0x60, nil), (0xFFFE, nil), (0xFFFF, 0), (0x10020, nil),
        ]
        for (codePoint, glyph) in expected {
            XCTAssertEqual(try self.glyph(codePoint), glyph, String(codePoint, radix: 16))
        }
    }

    func testTableWithoutAUsableSubtableIsATypedError() {
        var macintoshOnly = Self.table
        macintoshOnly[3] = 1
        var otherFormat = Self.table
        otherFormat[21] = 6
        for table in [macintoshOnly, otherFormat] {
            XCTAssertThrowsError(try CmapReader(table: BigEndianBytes(table))) {
                XCTAssertEqual($0 as? FontError, .noUnicodeCharacterMap)
            }
        }
    }

    func testTruncatedTableIsATypedError() {
        for length in [0, 3, 10, 22, 40, 70] {
            let table = BigEndianBytes(Array(Self.table.prefix(length)))
            XCTAssertThrowsError(try CmapReader(table: table), "\(length)") {
                XCTAssertTrue($0 is FontError)
            }
        }
    }
}
