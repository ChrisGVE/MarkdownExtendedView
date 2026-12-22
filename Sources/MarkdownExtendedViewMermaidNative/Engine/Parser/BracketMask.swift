// BracketMask.swift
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

/// Hides the content of labels, so that `A[wi-fi]` shows no arrow.
enum BracketMask {
    /// `text` with everything inside brackets, parentheses, braces and quotes
    /// replaced by spaces. The result has the same length and starts at index 0.
    static func mask(_ text: ScalarText) -> ScalarText {
        var square = 0
        var round = 0
        var curly = 0
        var isInDoubleQuotes = false
        var isInSingleQuotes = false
        var previous: Unicode.Scalar = "\0"
        var masked: [Unicode.Scalar] = []
        masked.reserveCapacity(text.count)

        for scalar in text {
            let isInBrackets = square > 0 || round > 0 || curly > 0
            let isQuoted = isInDoubleQuotes || isInSingleQuotes
            var isShown = !isInBrackets && !isQuoted
            switch scalar {
            case "[" where !isQuoted:
                square += 1
                isShown = true
            case "]" where !isQuoted && square > 0:
                square -= 1
                isShown = true
            case "(" where !isQuoted && !isInBrackets:
                round += 1
            case ")" where !isQuoted && round > 0:
                round -= 1
                isShown = true
            case "{" where !isQuoted && !isInBrackets:
                curly += 1
            case "}" where !isQuoted && curly > 0:
                curly -= 1
                isShown = true
            case "\"" where previous != "\\":
                isInDoubleQuotes.toggle()
            case "'" where previous != "\\":
                isInSingleQuotes.toggle()
            default:
                break
            }
            masked.append(isShown ? scalar : " ")
            previous = scalar
        }
        return masked[...]
    }

    /// The non-empty pieces of `text` between the `&` that stand outside brackets
    /// and quotes, trimmed. `A["x & y"]` is one piece.
    static func splitOnAmpersand(_ text: ScalarText) -> [ScalarText] {
        let masked = mask(text)
        var pieces: [ScalarText] = []
        var start = text.startIndex
        for (position, scalar) in zip(text.indices, masked) where scalar == "&" {
            pieces.append(text[start..<position].trimmed())
            start = position + 1
        }
        pieces.append(text[start...].trimmed())
        return pieces.filter { !$0.isEmpty }
    }
}
