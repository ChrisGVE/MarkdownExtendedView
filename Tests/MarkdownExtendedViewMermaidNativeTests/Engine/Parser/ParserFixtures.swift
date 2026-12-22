// ParserFixtures.swift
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

import Foundation

@testable import MarkdownExtendedViewMermaidNative

/// The Mermaid sources and recorded results that the parser tests read.
enum ParserFixtures {
    private static let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures")

    /// The Mermaid sources of the Rust renderer's own tests, by `kind/name`.
    static func sources() throws -> [String: String] {
        let root = folder.appendingPathComponent("Mermaid")
        var sources: [String: String] = [:]
        for kind in try FileManager.default.contentsOfDirectory(atPath: root.path) {
            let directory = root.appendingPathComponent(kind)
            for file in try FileManager.default.contentsOfDirectory(atPath: directory.path)
            where file.hasSuffix(".mmd") {
                let name = "\(kind)/\(file.dropLast(4))"
                sources[name] = try String(contentsOf: directory.appendingPathComponent(file), encoding: .utf8)
            }
        }
        return sources
    }

    /// What the Rust renderer made of one source.
    struct Recording: Decodable {
        var name: String
        var source: String
        /// The result of its validator alone: `ok` or the error.
        var validate: String
        /// The result of its parser alone: `ok`, the error or `panic`.
        var parse: String
        /// The result of both.
        var strict: String
        /// Every field of the parsed graph, in the format of `GraphDump`.
        var graph: [String]
    }

    static func recordings(_ name: String) throws -> [Recording] {
        try decode([Recording].self, name)
    }

    static func decode<Value: Decodable>(_ type: Value.Type, _ name: String) throws -> Value {
        let file = folder.appendingPathComponent("Parser").appendingPathComponent("\(name).json")
        return try JSONDecoder().decode(type, from: Data(contentsOf: file))
    }
}
