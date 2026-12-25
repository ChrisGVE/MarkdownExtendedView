// SequenceDocument.swift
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

/// A sequence diagram and what the Rust renderer, version 0.2.2 (commit 25e03e8), draws for it
/// in the modern theme.
///
/// `Fixtures/Render/Sequence/documents.json` holds the sequence diagrams of the Rust
/// repository and sources with every form of the syntax. A program that calls `parse_mermaid`,
/// `compute_layout` and `render_svg` of the Rust renderer wrote the documents. It puts the
/// activation bars that a source leaves open in the order of the participants' ids, because
/// the Rust renderer has them in a random one.
struct SequenceDocument: Decodable {
    /// The folder and the name of a file for a diagram of the Rust repository.
    let name: String
    let source: String
    /// Without the names of fonts.
    private(set) var svg: String

    var isFromRepository: Bool { ["benches/", "comparison_sources/"].contains(where: name.hasPrefix) }

    private struct File: Decodable {
        /// The definitions of the arrowheads. They are the same in all documents, which have
        /// `<defs/>` in their place.
        let defs: String
        let documents: [SequenceDocument]
    }

    static func all() throws -> [SequenceDocument] {
        let file = try decode(File.self, "documents")
        return file.documents.map {
            var document = $0
            document.svg = $0.svg.replacingOccurrences(of: "<defs/>", with: file.defs)
            return document
        }
    }

    /// The sources of the diagrams in `SequenceSVGRecording.Source.generated` by name.
    static func generatedSources() throws -> [String: String] {
        struct Entry: Decodable { let name, source: String }
        let entries = try decode([Entry].self, "sources").map { ($0.name, $0.source) }
        return Dictionary(entries) { first, _ in first }
    }

    private static func decode<Value: Decodable>(_ type: Value.Type, _ name: String) throws -> Value {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/Render/Sequence/\(name).json")
        return try JSONDecoder().decode(type, from: Data(contentsOf: file))
    }
}
