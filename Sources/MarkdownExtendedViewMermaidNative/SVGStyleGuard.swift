// SVGStyleGuard.swift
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

/// Cleans CSS, and attributes that stand for a CSS property.
///
/// Style sheets are cut into declarations in the way SVGView does it: at every brace
/// and semicolon, with blanks removed from the names. A reading by the rules of CSS
/// would miss what SVGView makes of `fi ll:rgb`.
enum SVGStyleGuard {
    /// Properties whose value can refer to a resource.
    private static let referring: Set<String> = [
        "fill", "stroke", "color", "stop-color", "filter", "mask", "clip-path", "cursor",
        "marker", "marker-start", "marker-mid", "marker-end",
    ]

    // MARK: - Style sheets and style attributes

    /// `css` without the declarations that are not safe. What is safe stays as written.
    static func clean(_ css: String, shortestDash: Double) -> String {
        // A `Character` would hide a semicolon that an accent follows.
        let scalars = css.unicodeScalars
        var output = ""
        var start = scalars.startIndex
        while start < scalars.endIndex {
            let end = scalars[start...].firstIndex { $0 == ";" || $0 == "{" || $0 == "}" } ?? scalars.endIndex
            let isSelector = end < scalars.endIndex && scalars[end] == "{"
            output += clean(
                declaration: css[start..<end], isSelector: isSelector, shortestDash: shortestDash
            )
            guard end < scalars.endIndex else { break }
            output += css[end..<scalars.index(after: end)]
            start = scalars.index(after: end)
        }
        return output
    }

    private static func clean(
        declaration: Substring, isSelector: Bool, shortestDash: Double
    ) -> String {
        if declaration.range(of: "@import", options: .caseInsensitive) != nil { return "" }
        // An escape can spell any word, `url` included. Diagrams have none.
        let scalars = declaration.unicodeScalars
        if !isSelector, scalars.contains("\\") { return "" }
        guard let colon = scalars.firstIndex(of: ":") else { return String(declaration) }

        let name = declaration[..<colon].trimmingCharacters(in: .whitespacesAndNewlines)
        let property = withoutBlanks(name).lowercased()
        let written = String(declaration[scalars.index(after: colon)...])
        let value = removingForeignURLs(from: written)
        // SVGView removes the blanks of a style before it reads the values.
        switch clean(withoutBlanks(value), of: property, shortestDash: shortestDash) {
        case nil: return ""
        case withoutBlanks(value): return "\(declaration[..<colon]):\(value)"
        case let replacement?: return "\(name):\(replacement)"
        }
    }

    private static func withoutBlanks(_ text: String) -> String {
        text.components(separatedBy: .whitespacesAndNewlines).joined()
    }

    // MARK: - One property

    /// A safe value for `property`, given in lowercase, or nil when it has to go.
    static func clean(_ value: String, of property: String, shortestDash: Double) -> String? {
        if SVGPaintGuard.properties.contains(property) {
            let inside = removingForeignURLs(from: value)
            let isSafe = [value, inside].allSatisfy { SVGPaintGuard.isSafe($0, for: property) }
            return isSafe ? inside : SVGPaintGuard.replacement
        }
        if referring.contains(property) { return removingForeignURLs(from: value) }
        if property == "stroke-dasharray" { 
            return SVGNumberList.isDashPattern(value, shortest: shortestDash) ? value : nil
        }
        if SVGNumberList.numericProperties.contains(property) {
            return SVGNumberList.isUsableNumber(value) ? value : nil
        }
        return value
    }

    // MARK: - References

    /// `value` with `none` in place of every `url(…)` that leads out of the document.
    /// Reads each character once.
    static func removingForeignURLs(from value: String) -> String {
        var output = ""
        var rest = value[...]
        while let opening = rest.range(of: "url(", options: .caseInsensitive) {
            let end = rest[opening.upperBound...].firstIndex(of: ")")
            let target = rest[opening.upperBound..<(end ?? rest.endIndex)]
                .trimmingCharacters(in: CharacterSet(charactersIn: "\"'").union(.whitespacesAndNewlines))
            let next = end.map(rest.index(after:)) ?? rest.endIndex
            let isInside = target.hasPrefix("#") || SVGAttributeGuard.isEmbeddedImage(target)
            output += rest[..<opening.lowerBound]
            output += isInside ? rest[opening.lowerBound..<next] : "none"
            rest = rest[next...]
        }
        return output + rest
    }
}
