// SVGAttributeGuard.swift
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

/// Decides which attributes of an SVG element are kept.
///
/// SVGView stops the app or never returns for some values, such as a list of points
/// with a letter in it. Those are removed or replaced. Names are compared without
/// regard to case and namespace prefix, which covers more than SVGView reads.
enum SVGAttributeGuard {
    /// The attributes of an element called `element` that may stay, with safe values.
    static func clean(
        _ attributes: [String: String], of element: String, shortestDash: Double
    ) -> [String: String] {
        var cleaned: [String: String] = [:]
        for (name, value) in attributes {
            let property = name.split(separator: ":").last.map { $0.lowercased() } ?? ""
            cleaned[name] = clean(value, of: property, in: element, shortestDash: shortestDash)
        }
        return cleaned
    }

    private static func clean(
        _ value: String, of property: String, in element: String, shortestDash: Double
    ) -> String? {
        // Event handlers, and the address that other links are relative to.
        if property.hasPrefix("on") || property == "base" || property == "src" { return nil }
        switch property {
        case "href": return isSafeLink(value, in: element) ? value : nil
        case "style": return SVGStyleGuard.clean(value, shortestDash: shortestDash)
        case "points": return SVGNumberList.points(value)
        case "transform", "gradienttransform", "patterntransform": return SVGNumberList.transform(value)
        case "viewbox": return SVGNumberList.isViewBox(value) ? value : nil
        case "preserveaspectratio": return isAspectRatio(value) ? value : nil
        case "d": return SVGNumberList.isPath(value) ? value : nil
        default: return SVGStyleGuard.clean(value, of: property, shortestDash: shortestDash)
        }
    }

    // MARK: - Links

    /// Whether a link stays inside the document. An image may also carry its data.
    private static func isSafeLink(_ link: String, in element: String) -> Bool {
        element == "image" ? isEmbeddedImage(link) : link.hasPrefix("#")
    }

    /// Whether `link` holds the data of an image. An embedded SVG document is refused,
    /// because it would not be cleaned.
    static func isEmbeddedImage(_ link: String) -> Bool {
        let link = link.prefix(24).lowercased()
        return link.hasPrefix("data:image/") && !link.hasPrefix("data:image/svg")
    }

    // MARK: - Aspect ratio

    /// Whether `value` is `none` or an alignment, with or without a scaling. SVGView
    /// cuts the alignment by position and stops the app when it is too short.
    private static func isAspectRatio(_ value: String) -> Bool {
        let words = value.components(separatedBy: " ")
        guard let alignment = words.first, words.count <= 2 else { return false }
        if words.count == 2, words[1] != "meet", words[1] != "slice" { return false }
        let positions = ["Min", "Mid", "Max"]
        return alignment == "none"
            || positions.contains { x in positions.contains { y in alignment == "x\(x)Y\(y)" } }
    }
}
