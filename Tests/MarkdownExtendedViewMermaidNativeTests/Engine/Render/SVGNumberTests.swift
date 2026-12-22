// SVGNumberTests.swift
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

final class SVGNumberTests: XCTestCase {
    /// Ties, powers of two and ten, the smallest and largest values, both zeros,
    /// NaN, the infinities and random values, as Rust formats them.
    func testMatchesRustForSelectedValues() throws {
        let rows = try RenderGoldens.rows(of: "numbers.txt")
        XCTAssertGreaterThan(rows.count, 4000)
        for row in rows {
            let value = try RenderGoldens.float(bits: row[0])
            XCTAssertEqual(shortest(value), row[1], "bits \(row[0])")
            for (places, expected) in zip(SVGDecimalPlaces.allCases, row[2...]) {
                XCTAssertEqual(fixed(value, places), expected, "bits \(row[0]), \(places)")
            }
        }
    }

    /// A sample spread evenly over every bit pattern. Each line holds the upper 8
    /// bits of the values and a hash of all their texts.
    func testMatchesRustAcrossAllBitPatterns() throws {
        let rows = try RenderGoldens.rows(of: "number-hashes.txt")
        XCTAssertEqual(rows.count, 256)
        for row in rows {
            let fields = row[0].split(separator: " ")
            let upperBits = try XCTUnwrap(UInt32(fields[0], radix: 16))
            XCTAssertEqual(hash(upperBits: upperBits, step: 1_048_573), UInt64(fields[1], radix: 16), row[0])
        }
    }

    func testAppendsAfterExistingBytes() {
        var bytes = Array("x=".utf8)
        SVGNumber.append(-1234.5, places: .two, to: &bytes)
        SVGNumber.append(.greatestFiniteMagnitude, places: .zero, to: &bytes)
        SVGNumber.appendShortest(0.25, to: &bytes)
        XCTAssertEqual(
            String(decoding: bytes, as: UTF8.self),
            "x=-1234.503402823466385288598117041834845169254400.25"
        )
    }

    private func fixed(_ value: Float, _ places: SVGDecimalPlaces) -> String {
        var bytes: [UInt8] = []
        SVGNumber.append(value, places: places, to: &bytes)
        return String(decoding: bytes, as: UTF8.self)
    }

    private func shortest(_ value: Float) -> String {
        var bytes: [UInt8] = []
        SVGNumber.appendShortest(value, to: &bytes)
        return String(decoding: bytes, as: UTF8.self)
    }

    /// The 64-bit FNV-1a hash of every formatter's text for each finite value.
    private func hash(upperBits: UInt32, step: UInt32) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        func add(_ byte: UInt8) { hash = (hash ^ UInt64(byte)) &* 0x100_0000_01b3 }
        for lowerBits in stride(from: UInt32(0), to: 1 << 24, by: Int(step)) {
            let value = Float(bitPattern: upperBits << 24 | lowerBits)
            guard value.isFinite else { continue }
            for text in [shortest(value)] + SVGDecimalPlaces.allCases.map({ fixed(value, $0) }) {
                text.utf8.forEach(add)
                add(0xff)
            }
        }
        return hash
    }
}
