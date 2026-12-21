// MermaidError.swift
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

/// A mistake in the source of a diagram.
///
/// Lines count from 1 over the source as written, comments included. Columns
/// count characters from 1 within the line.
enum MermaidParseError: Error, Equatable, Sendable {
    /// A name was used where it is not declared implicitly. `candidates` holds
    /// the declared names that resemble it, if any.
    case unknownParticipant(name: String, line: Int, candidates: [String])
    /// A block such as `subgraph`, `alt` or `loop` has no matching `end`.
    case unclosedSubgraph(openedAt: Int)
    /// `found` stands where the grammar requires `expected`.
    case unexpectedToken(line: Int, col: Int, found: String, expected: String)
    /// A directive such as `%%{init: … }%%` could not be read. `directive` is
    /// `unknown` when not even its name could be.
    case invalidDirective(line: Int, col: Int, directive: String, reason: String)

    /// The line at fault.
    var line: Int {
        switch self {
        case let .unknownParticipant(_, line, _),
             let .unexpectedToken(line, _, _, _),
             let .invalidDirective(line, _, _, _):
            return line
        case let .unclosedSubgraph(openedAt):
            return openedAt
        }
    }

    /// The column at fault, for the errors that know it.
    var column: Int? {
        switch self {
        case let .unexpectedToken(_, col, _, _), let .invalidDirective(_, col, _, _):
            return col
        case .unknownParticipant, .unclosedSubgraph:
            return nil
        }
    }
}

extension MermaidParseError: CustomStringConvertible {
    var description: String {
        switch self {
        case let .unknownParticipant(name, line, _):
            return "unknown participant '\(name)' at line \(line)"
        case let .unclosedSubgraph(openedAt):
            return "unclosed subgraph opened at line \(openedAt)"
        case let .unexpectedToken(line, col, found, expected):
            return "unexpected token '\(found)' at \(line):\(col); expected \(expected)"
        case let .invalidDirective(line, col, directive, reason):
            return "invalid directive '\(directive)' at \(line):\(col): \(reason)"
        }
    }
}

/// Any reason for which the engine produces no picture.
enum MermaidError: Error, Equatable, Sendable {
    case parse(MermaidParseError)
    /// The engine does not draw this kind; `nil` when the kind is not recognised.
    case unsupported(DiagramKind?)
    /// The diagram exceeds one of the `Limits`.
    case tooLarge
    /// The engine failed on a valid source. `reason` is for tests and debugging
    /// and is not reported to callers of the renderer.
    case internalFailure(reason: String)

    /// The error as reported to callers of the renderer.
    var renderResult: MermaidRenderResult {
        switch self {
        case let .parse(error):
            return .parseError(message: error.description, line: error.line, col: error.column)
        case let .unsupported(kind):
            return .unsupported(type: kind?.rawValue)
        case .tooLarge:
            return .renderError(message: "diagram too large")
        case .internalFailure:
            return .renderError(message: "internal error")
        }
    }
}
