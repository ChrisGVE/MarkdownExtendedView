// RenderGoldens.swift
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

/// Reads the values recorded from the Rust renderer, version 0.2.2, that the
/// tests in this folder compare with.
///
/// Every file holds one case per line, with fields separated by tabs.
enum RenderGoldens {
    /// The lines of `name` in `Fixtures/Render`, split into fields.
    static func rows(of name: String) throws -> [[String]] {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Render", isDirectory: true)
        let text = try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
        return text.split(separator: "\n").map { line in
            line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        }
    }

    /// The recorded markup of each case in `helpers.txt`, by case name.
    static func helpers() throws -> [String: String] {
        try Dictionary(uniqueKeysWithValues: rows(of: "helpers.txt").map { ($0[0], $0[1]) })
    }

    /// The `Float` whose bit pattern is written in hexadecimal.
    static func float(bits: some StringProtocol) throws -> Float {
        Float(bitPattern: try XCTUnwrap(UInt32(bits, radix: 16)))
    }
}
