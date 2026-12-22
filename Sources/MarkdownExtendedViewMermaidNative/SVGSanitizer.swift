// SVGSanitizer.swift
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
import protocol SVGView.XMLNode
import class SVGView.XMLText

/// Cleans an SVG document before SVGView shows it.
///
/// SVGView draws what it is given and checks little. Diagram authors control parts of
/// the document, so everything is removed from it that could load a resource, run a
/// script, stop the app or keep it busy without end.
///
/// The cleaning works on the parsed document, never on its text. Entities are
/// resolved by then, and a label that looks like an attribute cannot be mistaken for
/// one. What is kept:
///
///   1. elements on a fixed list, up to a fixed depth;
///   2. links to a part of the same document, and embedded images;
///   3. attributes other than event handlers, with values that SVGView can read, see
///      `SVGAttributeGuard`;
///   4. `use` and `clip-path` while they stay small when drawn, see
///      `SVGReferenceGuard`.
///
/// A document that declares its own entities or has no `svg` root is refused.
public enum SVGSanitizer {
    /// A cleaned copy of `svg`, or an empty text when the document is refused.
    ///
    /// A document that needs no cleaning is returned as it is. Otherwise the copy may
    /// order and quote the attributes in another way.
    public static func sanitize(_ svg: String) -> String {
        guard let cleaned = read(svg) else { return "" }
        return cleaned.isUnchanged ? svg : SVGTreeWriter.text(of: cleaned.root)
    }

    /// The cleaned document as the tree that SVGView reads, or nil when it is refused.
    static func tree(of svg: String) -> XMLElement? {
        read(svg)?.root
    }

    private static func read(_ svg: String) -> (root: XMLElement, isUnchanged: Bool)? {
        // No renderer writes a document type. With one, a short text can expand to a
        // very long one.
        guard !svg.contains("<!DOCTYPE"), !svg.contains("<!ENTITY") else { return nil }

        // A forbidden character would end the document where it stands.
        let readable = XMLCharacters.removingForbidden(from: svg)
        let reader = SVGTreeReader()
        let parser = XMLParser(data: Data(readable.utf8))
        parser.delegate = reader
        parser.parse()
        guard let root = reader.root else { return nil }
        let keepsReferences = SVGReferenceGuard.removeCostlyReferences(in: root)
        return (root, !reader.hasChanges && keepsReferences && readable.utf8.count == svg.utf8.count)
    }
}

/// Builds the tree of a document from the parts that `SVGSanitizer` keeps.
private final class SVGTreeReader: NSObject, XMLParserDelegate {
    /// Deeper elements are dropped. Drawing and freeing nested elements takes stack
    /// space for each level, and diagrams need fewer than ten levels.
    static let maximumDepth = 100

    /// What SVGView draws or looks up, and the harmless elements that diagrams use.
    static let elements: Set<String> = [
        "svg", "g", "use", "text", "tspan", "image", "rect", "circle", "ellipse", "line",
        "polygon", "polyline", "path", "defs", "marker", "clipPath", "mask", "symbol",
        "pattern", "linearGradient", "radialGradient", "stop", "style", "a", "title", "desc",
    ]

    private(set) var root: XMLElement?
    /// Whether the tree says something else than the text of the document.
    private(set) var hasChanges = false

    private var open: [XMLElement] = []
    /// Set by the root, see `SVGNumberList.shortestDash`.
    private var shortestDash = 0.0
    /// The number of open elements that are dropped, with all they contain.
    private var droppedDepth = 0

    func parser(
        _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
        qualifiedName: String?, attributes: [String: String] = [:]
    ) {
        let isAllowed = root == nil ? name == "svg" : Self.elements.contains(name)
        guard droppedDepth == 0, isAllowed, open.count < Self.maximumDepth else {
            droppedDepth += 1
            hasChanges = true
            return
        }
        if root == nil { shortestDash = SVGNumberList.shortestDash(in: attributes) }
        let cleaned = SVGAttributeGuard.clean(attributes, of: name, shortestDash: shortestDash)
        hasChanges = hasChanges || cleaned != attributes
        let element = XMLElement(name: name, attributes: cleaned)
        open.last?.contents.append(element)
        open.append(element)
        if root == nil { root = element }
    }

    func parser(
        _ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?
    ) {
        guard droppedDepth == 0 else {
            droppedDepth -= 1
            return
        }
        guard let element = open.popLast(), element.name == "style" else { return }
        for case let sheet as XMLText in element.contents {
            let cleaned = SVGStyleGuard.clean(sheet.text, shortestDash: shortestDash)
            hasChanges = hasChanges || cleaned != sheet.text
            sheet.text = cleaned
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard droppedDepth == 0, let element = open.last else { return }
        if let text = element.contents.last as? XMLText {
            text.text.append(string)
        } else {
            element.contents.append(XMLText(text: string))
        }
    }

    /// An instruction can name a style sheet to load.
    func parser(_ parser: XMLParser, foundProcessingInstructionWithTarget target: String, data: String?) {
        hasChanges = true
    }

    /// The tree then holds what came before the error, as with SVGView itself.
    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        hasChanges = true
        // A style sheet left open was not cleaned yet.
        for element in open where element.name == "style" { element.contents = [] }
    }
}

/// Writes a tree as text.
private enum SVGTreeWriter {
    static func text(of root: XMLElement) -> String {
        var bytes: [UInt8] = []
        append(root, to: &bytes)
        return String(decoding: bytes, as: UTF8.self)
    }

    private static func append(_ element: XMLElement, to bytes: inout [UInt8]) {
        bytes.append(contentsOf: "<\(element.name)".utf8)
        for (name, value) in element.attributes.sorted(by: { $0.key < $1.key }) {
            bytes.append(contentsOf: " \(name)=\"".utf8)
            XMLEscape.append(value, to: &bytes)
            bytes.append(UInt8(ascii: "\""))
        }
        guard !element.contents.isEmpty else {
            bytes.append(contentsOf: "/>".utf8)
            return
        }
        bytes.append(UInt8(ascii: ">"))
        for content in element.contents {
            if let child = content as? XMLElement {
                append(child, to: &bytes)
            } else if let text = content as? XMLText {
                XMLEscape.append(text.text, to: &bytes)
            }
        }
        bytes.append(contentsOf: "</\(element.name)>".utf8)
    }
}
