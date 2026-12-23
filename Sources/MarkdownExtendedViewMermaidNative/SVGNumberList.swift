// SVGNumberList.swift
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

/// Checks numbers and lists of numbers in SVG attributes.
enum SVGNumberList {
    /// Properties and attributes with a single number.
    static let numericProperties: Set<String> = [
        "x", "y", "x1", "y1", "x2", "y2", "cx", "cy", "fx", "fy", "r", "rx", "ry", "dx", "dy",
        "width", "height", "offset", "font-size", "opacity", "fill-opacity", "stroke-opacity",
        "stop-opacity", "stroke-width", "stroke-miterlimit", "stroke-dashoffset",
    ]

    /// Far beyond the size of any diagram, and far below where a number no longer fits
    /// into an integer.
    private static let largest = 1e9

    private static func isUsable(_ number: Double) -> Bool {
        number.isFinite && abs(number) <= largest
    }

    // MARK: - Single numbers

    /// Whether the number that `value` starts with can be drawn. A value without a
    /// number is ignored by SVGView and passes.
    static func isUsableNumber(_ value: String) -> Bool {
        // SVGView reads some numbers in one of these ways and some in the other.
        let whole = Double(value.replacingOccurrences(of: "%", with: ""))
        let leading = Scanner(string: value).scanDouble()
        return [whole, leading].allSatisfy { $0.map(isUsable) ?? true }
    }

    /// The shortest dash pattern worth drawing in a document with these root attributes.
    ///
    /// Drawing takes time for each dash, and a long label can make a shape so large that
    /// a line of short dashes blocks the app for a minute. A diagram is shown at the
    /// width of a page, where 5000 patterns side by side are too small to be seen.
    static func shortestDash(in attributes: [String: String]) -> Double {
        let size = SVGSizing.intrinsicSize(fromAttributes: attributes)
        return max(0.1, Double(max(size?.width ?? 0, size?.height ?? 0)) / 5000)
    }

    /// Whether `value` describes dashes that can be drawn, and that are together at
    /// least as long as `shortest`.
    static func isDashPattern(_ value: String, shortest: Double) -> Bool {
        let lengths = value.components(separatedBy: CharacterSet(charactersIn: " ,")).filter { !$0.isEmpty }
        guard lengths.allSatisfy(isUsableNumber) else { return false }
        let numbers = lengths.compactMap { Scanner(string: $0).scanDouble() }
        return numbers.isEmpty || numbers.allSatisfy { $0 >= 0 } && numbers.reduce(0, +) >= shortest
    }

    // MARK: - Lists

    /// Whether `value` gives an origin and a size that is not empty.
    static func isViewBox(_ value: String) -> Bool {
        let words = value.split { $0 == "," || $0.isWhitespace }
        let numbers = words.compactMap { Double($0) }.filter(isUsable)
        return words.count == 4 && numbers.count == 4 && numbers[2] > 0 && numbers[3] > 0
    }

    /// The points in `value` up to the first thing that is not a number. SVGView never
    /// returns when it meets one.
    static func points(_ value: String) -> String {
        var numbers: [Double] = []
        let scanner = Scanner(string: value)
        while !scanner.isAtEnd {
            let number = scanner.scanDouble()
            let comma = scanner.scanCharacters(from: [","])
            if number == nil, comma == nil { break }
            if let number {
                guard isUsable(number) else { break }
                numbers.append(number)
            }
        }
        return scanner.isAtEnd && numbers.allSatisfy(isUsable)
            ? value : numbers.map { "\($0)" }.joined(separator: " ")
    }

    /// Whether `value` can be drawn as a path. A path has to start with a move; other
    /// commands need a current point.
    static func isPath(_ value: String) -> Bool {
        guard let first = value.first(where: { !$0.isWhitespace }) else { return true }
        return first == "M" || first == "m"
    }

    // MARK: - Transforms

    /// More transforms than any renderer writes in one attribute. SVGView calls itself
    /// for each of them.
    private static let maximumTransforms = 32

    /// `value` written so that SVGView reads it at once, or nil when it is not a list
    /// of transforms. Its search for a transform can take time that doubles with every
    /// digit when the text only resembles one.
    static func transform(_ value: String) -> String? {
        var transforms: [String] = []
        var rest = value.drop(while: isSeparator)
        while !rest.isEmpty {
            guard
                transforms.count < maximumTransforms,
                let opening = rest.firstIndex(of: "("),
                let closing = rest[opening...].firstIndex(of: ")"),
                let numbers = arguments(rest[rest.index(after: opening)..<closing])
            else { return nil }
            let name = rest[..<opening].trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty, name.allSatisfy({ $0.isASCII && $0.isLetter }) else { return nil }
            transforms.append("\(name)(\(numbers.map(plain).joined(separator: ", ")))")
            rest = rest[rest.index(after: closing)...].drop(while: isSeparator)
        }
        let written = transforms.joined(separator: " ")
        return isSame(written, as: value) ? value : written
    }

    private static func isSeparator(_ character: Character) -> Bool {
        character == "," || character.isWhitespace
    }

    private static func arguments(_ text: Substring) -> [Double]? {
        let words = text.split(whereSeparator: isSeparator)
        guard (1...6).contains(words.count) else { return nil }
        let numbers = words.compactMap { Double($0) }.filter(isUsable)
        return numbers.count == words.count ? numbers : nil
    }

    /// `number` without a trailing `.0`.
    private static func plain(_ number: Double) -> String {
        number == number.rounded() ? String(Int64(number)) : "\(number)"
    }

    /// Whether two lists of transforms differ in nothing but the zeros at the end of a
    /// number, the sign of a zero and the separators.
    private static func isSame(_ written: String, as value: String) -> Bool {
        func words(_ text: String) -> [String] {
            text.split { isSeparator($0) || $0 == "(" || $0 == ")" }.map { word in
                guard word.contains("."), !word.contains("e") else { return String(word) }
                let digits = word.reversed().drop { $0 == "0" }.drop { $0 == "." }
                return digits.elementsEqual("0-") ? "0" : String(digits.reversed())
            }
        }
        let isTight = !value.contains("( ") && !value.contains(" (")
        return isTight && words(written) == words(value)
    }
}
