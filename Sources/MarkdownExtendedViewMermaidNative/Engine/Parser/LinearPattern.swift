// LinearPattern.swift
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

/// A part of an edge statement that a `LinearPattern` can locate.
enum PatternGroup: Int, CaseIterable {
    case left, start, firstDash, arrow, label, secondDash, end, right
}

/// The regular expressions that `LinearPattern` can match.
///
/// Where several ways to match exist, the order of preference is the usual one:
/// a greedy repetition prefers more, a lazy one fewer, a choice its first option.
indirect enum PatternExpression {
    /// One scalar that satisfies the predicate.
    case one((Unicode.Scalar) -> Bool)
    case sequence([PatternExpression])
    case choice([PatternExpression])
    /// The expression repeated, as often as possible when `isGreedy`.
    case many(PatternExpression, atLeastOne: Bool, isGreedy: Bool)
    /// The expression or nothing, preferably the expression.
    case optional(PatternExpression)
    case group(PatternGroup, PatternExpression)
}

/// A regular expression matched from the start of a text to its end, in time
/// proportional to the length of the text.
///
/// `NSRegularExpression` and the regular expressions of Swift try alternatives one
/// after the other, which takes quadratic time or worse on a long line that almost
/// matches. This type follows all alternatives at once, one scalar at a time, as
/// the regular expressions of the Rust renderer do, and finds the same match.
///
/// Every pattern ends with the group `right`, which takes all that is left of the
/// text and must not be empty.
struct LinearPattern {
    private enum Step {
        case consume((Unicode.Scalar) -> Bool)
        /// Continue at both steps, preferring the first.
        case fork(Int, Int)
        /// Record the position in a slot, two per group: its start, then its end.
        case save(Int)
        /// Take the rest of the text as the group `right`.
        case finish
    }

    private var steps: [Step] = []

    init(_ expression: PatternExpression) {
        compile(expression)
        steps.append(.finish)
    }

    private mutating func compile(_ expression: PatternExpression) {
        switch expression {
        case let .one(predicate):
            steps.append(.consume(predicate))
        case let .sequence(parts):
            parts.forEach { compile($0) }
        case let .choice(options):
            compileChoice(options)
        case let .many(part, atLeastOne, isGreedy):
            compileMany(part, atLeastOne: atLeastOne, isGreedy: isGreedy)
        case let .optional(part):
            let fork = reserveStep()
            compile(part)
            steps[fork] = .fork(fork + 1, steps.count)
        case let .group(group, part):
            steps.append(.save(2 * group.rawValue))
            compile(part)
            steps.append(.save(2 * group.rawValue + 1))
        }
    }

    private mutating func compileChoice(_ options: [PatternExpression]) {
        var exits: [Int] = []
        for (index, option) in options.enumerated() {
            guard index < options.count - 1 else {
                compile(option)
                break
            }
            let fork = reserveStep()
            compile(option)
            exits.append(reserveStep())
            steps[fork] = .fork(fork + 1, steps.count)
        }
        for exit in exits { steps[exit] = .fork(steps.count, steps.count) }
    }

    private mutating func compileMany(
        _ part: PatternExpression, atLeastOne: Bool, isGreedy: Bool
    ) {
        let start = steps.count
        if atLeastOne {
            compile(part)
            let next = steps.count + 1
            steps.append(isGreedy ? .fork(start, next) : .fork(next, start))
        } else {
            let fork = reserveStep()
            compile(part)
            steps.append(.fork(fork, fork))
            let next = steps.count
            steps[fork] = isGreedy ? .fork(fork + 1, next) : .fork(next, fork + 1)
        }
    }

    /// Add a step whose content is set once the steps after it are known.
    private mutating func reserveStep() -> Int {
        steps.append(.finish)
        return steps.count - 1
    }
}

// MARK: - Matching

extension LinearPattern {
    /// Where the groups of a pattern were found.
    struct Match {
        fileprivate var slots: [Int]

        /// The range of `group`, or `nil` when the match does not use it.
        subscript(group: PatternGroup) -> Range<Int>? {
            let start = slots[2 * group.rawValue]
            let end = slots[2 * group.rawValue + 1]
            return start >= 0 && end >= start ? start..<end : nil
        }
    }

    /// The ways to match that are still open at one position, best first.
    private struct Frontier {
        var steps: [Int] = []
        /// The slots of every open way, one after the other.
        var slots: [Int] = []
        /// Whether a step was reached at this position. The first way to reach it
        /// is the preferred one, so later ones are dropped.
        var isReached: [Bool]

        init(stepCount: Int) {
            isReached = Array(repeating: false, count: stepCount)
        }

        mutating func clear() {
            steps.removeAll(keepingCapacity: true)
            slots.removeAll(keepingCapacity: true)
            for index in isReached.indices { isReached[index] = false }
        }
    }

    private static let slotCount = 2 * PatternGroup.allCases.count

    /// The preferred way to match the whole of `text`, or `nil` if there is none.
    func match(_ text: ScalarText) -> Match? {
        var best: Match?
        var current = Frontier(stepCount: steps.count)
        var following = Frontier(stepCount: steps.count)
        var slots = Array(repeating: -1, count: Self.slotCount)
        follow(0, at: text.startIndex, slots: &slots, into: &current)
        for (position, scalar) in zip(text.indices, text) {
            following.clear()
            ways: for (way, step) in current.steps.enumerated() {
                switch steps[step] {
                case let .consume(accepts) where accepts(scalar):
                    let first = way * Self.slotCount
                    slots.replaceSubrange(
                        slots.indices, with: current.slots[first..<(first + Self.slotCount)]
                    )
                    follow(step + 1, at: position + 1, slots: &slots, into: &following)
                case .finish:
                    let first = way * Self.slotCount
                    var found = Array(current.slots[first..<(first + Self.slotCount)])
                    found[2 * PatternGroup.right.rawValue] = position
                    found[2 * PatternGroup.right.rawValue + 1] = text.endIndex
                    best = Match(slots: found)
                    // Every way after this one is less preferred.
                    break ways
                default:
                    break
                }
            }
            if following.steps.isEmpty { break }
            swap(&current, &following)
        }
        return best
    }

    /// Add to `frontier` every way that leads from `step` to a scalar to consume
    /// or to the end of the pattern.
    private func follow(
        _ step: Int, at position: Int, slots: inout [Int], into frontier: inout Frontier
    ) {
        guard !frontier.isReached[step] else { return }
        frontier.isReached[step] = true
        switch steps[step] {
        case .consume, .finish:
            frontier.steps.append(step)
            frontier.slots.append(contentsOf: slots)
        case let .fork(first, second):
            follow(first, at: position, slots: &slots, into: &frontier)
            follow(second, at: position, slots: &slots, into: &frontier)
        case let .save(slot):
            let previous = slots[slot]
            slots[slot] = position
            follow(step + 1, at: position, slots: &slots, into: &frontier)
            slots[slot] = previous
        }
    }
}
