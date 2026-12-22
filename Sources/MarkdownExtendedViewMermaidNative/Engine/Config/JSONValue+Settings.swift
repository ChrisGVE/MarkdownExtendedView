// JSONValue+Settings.swift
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

/// Typed readings of a directive value. Each is `nil` when the value has another
/// type; no reading converts between text and numbers unless it says so.
extension JSONValue {
    /// The text, without the characters that could end the context it is written
    /// into. The result may be empty.
    func authorText(for context: InjectionFilter.Context) -> String? {
        guard case .string(let text) = self else { return nil }
        return InjectionFilter.strip(text, for: context)
    }

    /// The number, narrowed to `Float`.
    ///
    /// Infinity and not-a-number, which JSON5 can spell, do not count as numbers.
    /// A finite number beyond the range of `Float` becomes infinite.
    var float: Float? {
        guard case .number(let number) = self, number.isFinite else { return nil }
        return Float(number)
    }

    /// The number, if it is whole, not negative and below 2^64.
    ///
    /// A number written with a point or an exponent, such as `4.0`, counts as
    /// whole here. A number beyond the range of `Int` becomes `Int.max`.
    var unsignedInteger: Int? {
        guard case .number(let number) = self,
              number.sign == .plus,
              number < 0x1p64,
              number.rounded(.towardZero) == number
        else { return nil }
        return Int(exactly: number) ?? Int.max
    }

    /// A width-to-height ratio: a number, a text such as `16:9`, `4/3` or `1.5`,
    /// or an object with a numeric `width` and `height`.
    ///
    /// Every number must be finite and positive. A quotient of two such numbers
    /// can still be 0 or infinite, and is then returned as it is.
    var aspectRatio: Float? {
        switch self {
        case .number:
            return Self.positive(float)
        case .string(let text):
            return Self.aspectRatio(from: text)
        case .object:
            return Self.quotient(self["width"]?.float, self["height"]?.float)
        case .null, .bool, .array:
            return nil
        }
    }

    /// Read a ratio from text. The first colon separates the two parts; the first
    /// slash does so only when there is no colon.
    private static func aspectRatio(from text: String) -> Float? {
        let trimmed = FloatText.trimmed(text[...])
        let scalars = trimmed.unicodeScalars
        guard let separator = scalars.firstIndex(of: ":") ?? scalars.firstIndex(of: "/") else {
            return positive(FloatText.parse(trimmed))
        }
        let width = Substring(scalars[..<separator])
        let height = Substring(scalars[scalars.index(after: separator)...])
        return quotient(
            FloatText.parse(FloatText.trimmed(width)),
            FloatText.parse(FloatText.trimmed(height))
        )
    }

    private static func quotient(_ width: Float?, _ height: Float?) -> Float? {
        guard let width = positive(width), let height = positive(height) else { return nil }
        return width / height
    }

    /// `number` if it is finite and above 0.
    private static func positive(_ number: Float?) -> Float? {
        guard let number, number.isFinite, number > 0 else { return nil }
        return number
    }
}
