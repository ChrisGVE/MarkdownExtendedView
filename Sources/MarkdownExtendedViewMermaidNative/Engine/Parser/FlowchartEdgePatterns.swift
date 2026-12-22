// FlowchartEdgePatterns.swift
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

/// The shapes that an edge statement can take, and the arrows inside one.
///
/// A line pattern such as `--`, `-.-` or `==` is a run of the scalars `-`, `.`,
/// `=`, `o` and `x` with at least one `-` or `=`. An arrow is a line pattern with
/// an optional `<` before it and an optional `>` after it.
enum FlowchartEdgePatterns {
    /// `A -->|label| B`
    static let pipeLabel = LinearPattern(.sequence([
        left, spaces, .group(.arrow, arrow),
        scalar("|"), .group(.label, .many(any, atLeastOne: true, isGreedy: false)), scalar("|"),
        spaces,
    ]))

    /// `A -- "label" --> B`
    static let quotedLabel = LinearPattern(.sequence([
        left, spaces, tail, .group(.firstDash, dashes()),
        someSpaces, scalar("\""),
        .group(.label, .many(.one { $0 != "\"" }, atLeastOne: true, isGreedy: true)),
        scalar("\""), someSpaces,
        .group(.secondDash, dashes()), head, spaces,
    ]))

    /// `A -- label --> B`
    static let plainLabel = LinearPattern(.sequence([
        left, spaces, tail, .group(.firstDash, dashes()),
        someSpaces,
        .group(.label, .many(.one { !isAngleOrEquals($0) }, atLeastOne: true, isGreedy: false)),
        someSpaces,
        .group(.secondDash, dashes()), head, spaces,
    ]))

    /// `A -.label.-> B`
    static let dottedLabel = LinearPattern(.sequence([
        left, spaces, tail, .group(.firstDash, dashes { $0 != "." }),
        scalar("."),
        .group(.label, .sequence([
            .one { !isAngleOrEquals($0) && $0 != "|" },
            .many(any, atLeastOne: false, isGreedy: false),
        ])),
        scalar("."),
        .group(.secondDash, dashes()), head, spaces,
    ]))

    /// `A --> B`
    static let unlabelled = LinearPattern(.sequence([
        left, spaces, .group(.arrow, arrow), spaces,
    ]))

    // MARK: Building blocks

    private static let any = PatternExpression.one { $0 != "\n" }
    private static let spaces = PatternExpression.many(.one(\.isSpace), atLeastOne: false, isGreedy: true)
    private static let someSpaces = PatternExpression.many(.one(\.isSpace), atLeastOne: true, isGreedy: true)
    private static let left = PatternExpression.group(.left, .many(any, atLeastOne: true, isGreedy: false))
    private static let tail = PatternExpression.optional(.group(.start, scalar("<")))
    private static let head = PatternExpression.optional(.group(.end, scalar(">")))

    /// Both heads, then the tail alone, then the head alone, then neither.
    private static let arrow = PatternExpression.choice([
        .sequence([scalar("<"), dashes(), scalar(">")]),
        .sequence([scalar("<"), dashes()]),
        .sequence([dashes(), scalar(">")]),
        dashes(),
    ])

    private static func scalar(_ expected: Unicode.Scalar) -> PatternExpression {
        .one { $0 == expected }
    }

    /// A line pattern made of the scalars that `isAllowed` accepts.
    private static func dashes(
        where isAllowed: @escaping (Unicode.Scalar) -> Bool = { _ in true }
    ) -> PatternExpression {
        let part = PatternExpression.many(
            .one { isLineScalar($0) && isAllowed($0) }, atLeastOne: false, isGreedy: true
        )
        return .sequence([part, .many(.one(isDash), atLeastOne: true, isGreedy: true), part])
    }

    private static func isLineScalar(_ scalar: Unicode.Scalar) -> Bool {
        scalar == "." || scalar == "o" || scalar == "x" || isDash(scalar)
    }

    private static func isDash(_ scalar: Unicode.Scalar) -> Bool {
        scalar == "-" || scalar == "="
    }

    private static func isAngleOrEquals(_ scalar: Unicode.Scalar) -> Bool {
        scalar == "<" || scalar == ">" || scalar == "="
    }

    // MARK: Arrows

    /// The arrows of `text`, from left to right.
    static func arrows(in text: ScalarText) -> [Range<Int>] {
        var arrows: [Range<Int>] = []
        var rest = text
        while let start = rest.firstIndex(where: isLineScalar) {
            let run = rest[start...].prefix(while: isLineScalar)
            var end = run.endIndex
            if run.contains(where: isDash) {
                let hasTail = start > rest.startIndex && rest[start - 1] == "<"
                if end < rest.endIndex && rest[end] == ">" { end += 1 }
                arrows.append((hasTail ? start - 1 : start)..<end)
            }
            rest = rest[end...]
        }
        return arrows
    }
}
