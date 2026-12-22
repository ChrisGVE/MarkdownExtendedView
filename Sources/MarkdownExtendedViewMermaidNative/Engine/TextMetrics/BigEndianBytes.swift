// BigEndianBytes.swift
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

/// Reads the big-endian numbers that TrueType tables are made of.
///
/// Positions count from the start of the range the value covers. A read outside
/// that range gives `nil`.
struct BigEndianBytes: Sendable {
    private let storage: [UInt8]
    private let range: Range<Int>

    init(_ bytes: [UInt8]) {
        storage = bytes
        range = bytes.indices
    }

    private init(storage: [UInt8], range: Range<Int>) {
        self.storage = storage
        self.range = range
    }

    var count: Int { range.count }

    /// The bytes from `position` on: `length` of them, or all when it is `nil`.
    func slice(from position: Int, length: Int? = nil) -> BigEndianBytes? {
        guard position >= 0, position <= count else { return nil }
        let available = count - position
        let taken = length ?? available
        guard taken >= 0, taken <= available else { return nil }
        let start = range.lowerBound + position
        return BigEndianBytes(storage: storage, range: start..<(start + taken))
    }

    func uint16(at position: Int) -> UInt16? {
        guard position >= 0, position <= count - 2 else { return nil }
        let start = range.lowerBound + position
        return UInt16(storage[start]) << 8 | UInt16(storage[start + 1])
    }

    func uint32(at position: Int) -> UInt32? {
        guard let high = uint16(at: position), let low = uint16(at: position + 2) else {
            return nil
        }
        return UInt32(high) << 16 | UInt32(low)
    }

    /// `count` consecutive 16-bit numbers from `position` on.
    func uint16Array(at position: Int, count: Int) -> [UInt16]? {
        guard let bytes = slice(from: position, length: count * 2) else { return nil }
        return (0..<count).compactMap { bytes.uint16(at: $0 * 2) }
    }
}
