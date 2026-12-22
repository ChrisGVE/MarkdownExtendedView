// SVGPaintGuard.swift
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

/// Replaces colours in an SVG document on which SVGView stops the app.
///
/// SVGView reads colours without checking them. An incomplete one such as `rgb` or
/// `url()`, a number too large for an integer, or a `color` that refers to itself
/// ends the process. The author of a diagram can write any of these.
enum SVGPaintGuard {
    /// Stands for a colour that cannot be shown, as in the Swift engine.
    static let replacement = DisplayColor.unrecognized.code

    /// The properties that SVGView reads as colours.
    private static let properties = "fill|stroke|color|stop-color"

    // MARK: - Where colours are written

    /// Replace unsafe colours in the attributes of one start tag, those in its
    /// `style` attribute included.
    static func cleanTag(_ tag: String) -> String {
        let attribute = "(?<=\\s)(?:\(properties)|style)\\s*=\\s*(?:\"[^\"]*\"|'[^']*')"
        return SVGSanitizer.rewriteMatches(in: tag, pattern: attribute) { attribute in
            guard let equals = attribute.firstIndex(of: "=") else { return attribute }
            let name = attribute[..<equals].trimmingCharacters(in: .whitespacesAndNewlines)
            let quoted = attribute[attribute.index(after: equals)...]
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let value = String(quoted.dropFirst().dropLast())

            if name.lowercased() == "style" {
                let cleaned = cleanDeclarations(value)
                return cleaned == value ? attribute : "\(name)=\(quoted.prefix(1))\(cleaned)\(quoted.suffix(1))"
            }
            return isSafe(decodingEntities(value), for: name) ? attribute : "\(name)=\"\(replacement)\""
        }
    }

    /// Replace unsafe colours in CSS declarations, `property: value; …`, with or
    /// without the selectors and braces of a style sheet around them.
    static func cleanDeclarations(_ css: String) -> String {
        // An entity ends in a semicolon, which does not end the declaration.
        let value = "(?:&[#\\w]+;|[^;{}])*+"
        let declaration = "(?<![\\w-])(?:\(properties))\\s*:\(value)"
        return SVGSanitizer.rewriteMatches(in: css, pattern: declaration) { declaration in
            guard let colon = declaration.firstIndex(of: ":") else { return declaration }
            let name = declaration[..<colon].trimmingCharacters(in: .whitespacesAndNewlines)
            // SVGView removes blanks from styles before it reads them.
            let value = decodingEntities(String(declaration[declaration.index(after: colon)...]))
                .components(separatedBy: .whitespacesAndNewlines).joined()
            return isSafe(value, for: name) ? declaration : "\(name):\(replacement)"
        }
    }

    // MARK: - What SVGView can read

    /// Whether SVGView reads `value` without stopping the app. The checks follow the
    /// steps of its colour parser.
    static func isSafe(_ value: String, for property: String) -> Bool {
        // It takes the identifier from between `url(#` and `)` by counting.
        if value.hasPrefix("url"), value.count < "url(#)".count { return false }

        let color = value.replacingOccurrences(of: " ", with: "")
        if color == "currentColor" {
            // The value of `color` is looked up again without end.
            return property.lowercased() != "color"
        }
        if color.hasPrefix("rgb") { return isSafeRGB(color) }

        // Anything else is read as a hexadecimal number and stored as a signed one.
        var number: UInt64 = 0
        Scanner(string: color.replacingOccurrences(of: "#", with: "")).scanHexInt64(&number)
        return number <= UInt64(Int64.max)
    }

    private static func isSafeRGB(_ color: String) -> Bool {
        guard color.count >= "rgb(".count else { return false }
        let channels = color.dropFirst("rgb(".count)
            .filter { $0 != "%" && $0 != ")" }
            .components(separatedBy: ",")
            .compactMap(Double.init)
        // Percentages are multiplied by 2.55 before they become integers. This limit
        // leaves room for that and is far beyond any meaningful channel.
        return channels.allSatisfy { $0.isFinite && abs($0) <= 1_000_000 }
    }

    // MARK: - Entities

    /// `text` with character references resolved, as the XML parser does it before
    /// SVGView sees the value.
    static func decodingEntities(_ text: String) -> String {
        guard text.contains("&") else { return text }
        return SVGSanitizer.rewriteMatches(in: text, pattern: "&(?:#x[0-9a-f]+|#[0-9]+|\\w+);") { entity in
            let name = entity.dropFirst().dropLast()
            if name.hasPrefix("#") {
                let digits = name.dropFirst()
                let isHexadecimal = digits.first == "x" || digits.first == "X"
                let code = isHexadecimal ? UInt32(digits.dropFirst(), radix: 16) : UInt32(digits)
                return code.flatMap(Unicode.Scalar.init).map { String(Character($0)) } ?? entity
            }
            return namedEntities[String(name)] ?? entity
        }
    }

    private static let namedEntities = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'"]
}
