// FlowchartParser+Links.swift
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

extension FlowchartParser {
    /// Read `click A "url" "title" _blank`, also written with `link` or `href`.
    ///
    /// - Returns: `nil` when the statement is not a link, or calls a function.
    static func link(in statement: ScalarText) -> (id: String, link: NodeLink)? {
        guard let keyword = ["click", "link"].first(where: { startsWithKeyword(statement, $0) }) else {
            return nil
        }
        var words = quotedWords(in: statement.dropFirst(keyword.count))[...]
        guard words.count >= 2, let id = words.popFirst(), let action = words.first,
              action.asciiLowercased() != "call"
        else { return nil }
        if action.asciiLowercased() == "href" { words = words.dropFirst() }
        guard let url = words.popFirst() else { return nil }

        var link = NodeLink(url: url)
        if let title = words.first, title.unicodeScalars.first != "_" {
            link.title = title
            words = words.dropFirst()
        }
        if let target = words.first, target.unicodeScalars.first == "_" { link.target = target }
        return (id, link)
    }

    private static func startsWithKeyword(_ statement: ScalarText, _ keyword: String) -> Bool {
        let start = statement.prefix(keyword.count + 1)
        return start.last == " " && start.dropLast().equalsIgnoringASCIICase(keyword)
    }

    /// The words of `text`. Quotes keep whitespace inside a word and are dropped;
    /// a backslash keeps the scalar after it as it is and is dropped as well.
    private static func quotedWords(in text: ScalarText) -> [String] {
        var words: [String] = []
        var word: [Unicode.Scalar] = []
        var quote: Unicode.Scalar?
        var isEscaped = false
        for scalar in text {
            if isEscaped {
                word.append(scalar)
                isEscaped = false
            } else if scalar == "\\" {
                isEscaped = true
            } else if let open = quote {
                if scalar == open { quote = nil } else { word.append(scalar) }
            } else if scalar == "\"" || scalar == "'" {
                quote = scalar
            } else if !scalar.isSpace {
                word.append(scalar)
            } else if !word.isEmpty {
                words.append(ScalarText(word).string)
                word = []
            }
        }
        if !word.isEmpty { words.append(ScalarText(word).string) }
        return words
    }
}
