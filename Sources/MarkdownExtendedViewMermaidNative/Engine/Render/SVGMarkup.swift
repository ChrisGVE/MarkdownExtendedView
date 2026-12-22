// SVGMarkup.swift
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

/// A piece of SVG markup, written as a string literal with typed gaps.
///
///     let bar: SVGMarkup = "<rect \(rect: frame) \(fill: color)/>"
///
/// A plain `String` does not fit in a gap: it must say whether it is a colour,
/// another attribute value, text or a style value, and is then made safe for that
/// place. Numbers go through `SVGNumber`. So a value taken from a diagram's source
/// cannot add markup of its own.
///
/// A number that is not finite is written as 0 and remembered, and `finished()`
/// then fails instead of returning the markup.
struct SVGMarkup: Equatable, Sendable {
    /// The markup as UTF-8.
    private var bytes: [UInt8] = []
    private var hasNonFiniteNumber = false

    init() {}

    var isEmpty: Bool { bytes.isEmpty }

    mutating func append(_ other: SVGMarkup) {
        bytes.append(contentsOf: other.bytes)
        hasNonFiniteNumber = hasNonFiniteNumber || other.hasNonFiniteNumber
    }

    /// The markup as text.
    ///
    /// Throws `MermaidError.internalFailure` when a number in it was not finite: a
    /// viewer would reject the attribute or draw the element in a wrong place.
    func finished() throws -> String {
        guard !hasNonFiniteNumber else {
            throw MermaidError.internalFailure(reason: "a number in the SVG is not finite")
        }
        return String(decoding: bytes, as: UTF8.self)
    }

    private mutating func append(_ value: Float, write: (Float, inout [UInt8]) -> Void) {
        if value.isFinite {
            write(value, &bytes)
        } else {
            bytes.append(UInt8(ascii: "0"))
            hasNonFiniteNumber = true
        }
    }
}

extension SVGMarkup: ExpressibleByStringInterpolation {
    init(stringLiteral value: StaticString) {
        append(literal: value)
    }

    init(stringInterpolation: StringInterpolation) {
        self = stringInterpolation.markup
    }

    /// Literals are `StaticString`, so text made at run time can never pass as one.
    private mutating func append(literal: StaticString) {
        literal.withUTF8Buffer { bytes.append(contentsOf: $0) }
    }

    struct StringInterpolation: StringInterpolationProtocol {
        fileprivate var markup = SVGMarkup()

        init(literalCapacity: Int, interpolationCount: Int) {
            markup.bytes.reserveCapacity(literalCapacity + interpolationCount * 8)
        }

        mutating func appendLiteral(_ literal: StaticString) {
            markup.append(literal: literal)
        }

        /// A number with the fewest digits that identify it.
        mutating func appendInterpolation(_ value: Float) {
            markup.append(value) { SVGNumber.appendShortest($0, to: &$1) }
        }

        /// A number rounded to a fixed count of decimals.
        mutating func appendInterpolation(_ value: Float, _ places: SVGDecimalPlaces) {
            markup.append(value) { SVGNumber.append($0, places: places, to: &$1) }
        }

        mutating func appendInterpolation(_ value: Int) {
            markup.bytes.append(contentsOf: String(value).utf8)
        }

        /// A fixed word chosen by the program, such as the name of a marker.
        mutating func appendInterpolation(_ word: StaticString) {
            markup.append(literal: word)
        }

        mutating func appendInterpolation(_ other: SVGMarkup) {
            markup.append(other)
        }

        /// Text between tags, or an attribute whose exact value must survive. Every
        /// character is kept, the reserved ones as entities.
        mutating func appendInterpolation(text: String) {
            XMLEscape.append(text, to: &markup.bytes)
        }

        /// The value of an attribute, given between double quotes in the literal.
        ///
        /// Characters that could end the attribute are removed. An ampersand is
        /// escaped, because a bare one makes the whole document unreadable.
        mutating func appendInterpolation(attribute value: String) {
            XMLEscape.append(InjectionFilter.strip(value, for: .attribute), to: &markup.bytes)
        }

        /// The value of a property inside an inline `<style>` element.
        mutating func appendInterpolation(style value: String) {
            XMLEscape.append(InjectionFilter.strip(value, for: .styleProperty), to: &markup.bytes)
        }
    }
}
