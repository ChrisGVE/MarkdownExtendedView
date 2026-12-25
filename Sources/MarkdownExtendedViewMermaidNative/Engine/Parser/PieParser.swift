// PieParser.swift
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

/// Parses pie charts.
///
/// The parser reads one line at a time. A line that starts with a keyword, in any ASCII
/// case, cannot be a slice, even when it goes on as one: `Pie dough : 3` is a header.
enum PieParser {
    /// Parse `text`.
    ///
    /// A line that is neither a statement nor a slice is ignored.
    ///
    /// - Throws: `MermaidSyntaxError` for a broken directive; `CancellationError`.
    static func parse(_ text: ScalarText) throws -> ParsedDiagram {
        let preprocessed = try Preprocessor.trimmedLines(of: text)
        var graph = Graph()
        graph.kind = .pie
        for line in preprocessed.lines {
            try Task.checkCancellation()
            read(line, into: &graph)
        }
        return ParsedDiagram(graph: graph, settings: preprocessed.settings)
    }

    private static func read(_ line: ScalarText, into graph: inout Graph) {
        if line.hasPrefixIgnoringASCIICase("pie") {
            readHeader(line, into: &graph)
        } else if line.hasPrefixIgnoringASCIICase("showdata") {
            graph.pieShowData = true
        } else if line.hasPrefixIgnoringASCIICase("title") {
            setTitle(line.dropFirst("title".count), of: &graph)
        } else if let slice = slice(line) {
            graph.pieSlices.append(slice)
        }
    }

    /// Read `pie showData title My Title`. Both options may be missing.
    private static func readHeader(_ line: ScalarText, into graph: inout Graph) {
        // The lower-cased copy counts from 0.
        let lowercased = line.asciiLowercased()
        if lowercased.firstRange(of: "showdata") != nil { graph.pieShowData = true }
        if let keyword = lowercased.firstRange(of: "title") {
            setTitle(line.dropFirst(keyword.upperBound), of: &graph)
        }
    }

    /// An empty title leaves the one set before in place.
    private static func setTitle(_ text: ScalarText, of graph: inout Graph) {
        let title = text.trimmed()
        if !title.isEmpty { graph.pieTitle = title.string }
    }

    /// Read `"label" : value`. `nil` without a label, or when the value is no number.
    private static func slice(_ line: ScalarText) -> PieSlice? {
        guard let (label, value) = line.splitOnce(":"),
              let number = NumberSyntax.float(value.trimmed())
        else { return nil }
        let name = NodeToken.removingQuotes(from: label)
        return name.isEmpty ? nil : PieSlice(label: name, value: number)
    }
}
