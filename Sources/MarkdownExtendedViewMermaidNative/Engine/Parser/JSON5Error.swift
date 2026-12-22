// JSON5Error.swift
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

/// Why a text is not JSON5.
///
/// The wording is that of the Rust renderer, which shows it to the author of the
/// diagram.
struct JSON5Error: Error, Equatable {
    /// A place in the text, both parts counted from 1.
    struct Position: Equatable {
        var line: Int
        var column: Int
    }

    var message: String
    /// `nil` when the text ended too early outside any object or array.
    var position: Position?
}

extension JSON5Error: CustomStringConvertible {
    var description: String {
        guard let position else { return message }
        return "\(message) at line \(position.line) column \(position.column)"
    }
}

extension JSON5Error.Position {
    /// The place of `offset`, an index into `text`. A carriage return followed by
    /// a line feed is one line end.
    init(of offset: Int, in text: ScalarText) {
        line = 1
        column = 1
        var previous: Unicode.Scalar?
        for scalar in text[..<offset] {
            if scalar == "\n" && previous == "\r" {
                // The carriage return already ended the line.
            } else if JSON5Reader.isLineEnd(scalar) {
                line += 1
                column = 1
            } else {
                column += 1
            }
            previous = scalar
        }
    }
}
