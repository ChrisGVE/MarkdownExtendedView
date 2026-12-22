// SVGReferenceGuard.swift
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

import class SVGView.XMLElement

/// Keeps `use` and `clip-path` from making a small document endless.
///
/// SVGView draws the element that is referred to again at every reference. A
/// `clip-path` that leads back to itself never ends, and a few levels of `use` that
/// each refer to several others give billions of elements.
enum SVGReferenceGuard {
    /// The most elements that references may add to those in the document.
    private static let maximumAddedElements = 10_000

    private struct TooCostly: Error {}

    /// Remove every reference in the document if drawing it would go too deep or draw
    /// too many elements. Returns whether they stay.
    static func removeCostlyReferences(in root: XMLElement) -> Bool {
        var elements: [XMLElement] = []
        var pending = [root]
        while let element = pending.popLast() {
            elements.append(element)
            // In reverse, so that elements are listed in the order of the document.
            pending.append(contentsOf: element.contents.reversed().compactMap { $0 as? XMLElement })
        }
        let referring = elements.filter { !references(of: $0).isEmpty }
        guard !referring.isEmpty else { return true }

        // The last of several elements with the same identifier counts, as in SVGView.
        var targets: [String: XMLElement] = [:]
        for element in elements {
            if let id = element.attributes["id"] ?? element.attributes["xml:id"] { targets[id] = element }
        }
        var measure = Measure(targets: targets, maximum: elements.count + maximumAddedElements)
        if (try? measure.size(of: root, depth: 0)) != nil { return true }
        for element in referring {
            element.attributes["clip-path"] = nil
            if element.name == "use" { element.attributes["xlink:href"] = nil }
        }
        return false
    }

    /// The identifiers that an element refers to, read as SVGView reads them.
    private static func references(of element: XMLElement) -> [String] {
        var identifiers: [String] = []
        if let clip = element.attributes["clip-path"] {
            identifiers.append(
                clip.replacingOccurrences(of: "url(#", with: "").replacingOccurrences(of: ")", with: "")
            )
        }
        if element.name == "use", let link = element.attributes["xlink:href"] {
            identifiers.append(link.replacingOccurrences(of: "#", with: ""))
        }
        return identifiers
    }

    /// Counts the elements that are drawn, with those behind references.
    private struct Measure {
        /// Enough for the deepest document and references as deep again. An endless
        /// reference goes past it.
        private static let maximumDepth = 200

        let targets: [String: XMLElement]
        let maximum: Int
        private var known: [ObjectIdentifier: (count: Int, height: Int)] = [:]

        init(targets: [String: XMLElement], maximum: Int) {
            self.targets = targets
            self.maximum = maximum
        }

        mutating func size(of element: XMLElement, depth: Int) throws -> (count: Int, height: Int) {
            if let size = known[ObjectIdentifier(element)] {
                guard depth + size.height <= Self.maximumDepth else { throw TooCostly() }
                return size
            }
            guard depth < Self.maximumDepth else { throw TooCostly() }
            var (count, height) = (1, 1)
            let children = element.contents.compactMap { $0 as? XMLElement }
            for next in children + references(of: element).compactMap({ targets[$0] }) {
                let size = try size(of: next, depth: depth + 1)
                count += size.count
                height = max(height, size.height + 1)
                guard count <= maximum else { throw TooCostly() }
            }
            known[ObjectIdentifier(element)] = (count, height)
            return (count, height)
        }
    }
}
