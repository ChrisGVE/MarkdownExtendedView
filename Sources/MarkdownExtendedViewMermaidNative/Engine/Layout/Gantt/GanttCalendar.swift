// GanttCalendar.swift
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

/// Converts between dates and days since 1970, and reads durations.
///
/// Authors can write any year. The arithmetic wraps around where the Rust renderer does,
/// so a date millions of years away gets a wrong place, but never stops the program.
enum GanttCalendar {
    /// The days from 1970-01-01 to a date such as `2026-01-31`, `2026/01/31` or
    /// `2026.01.31`.
    ///
    /// `nil` when `text` is anything else. Every month may have 31 days: February 30 is
    /// March 2.
    static func day(_ text: String) -> Int32? {
        let parts = ScalarText(text).trimmed().pieces { $0 == "-" || $0 == "/" || $0 == "." }
        guard parts.count == 3,
              let year = number(parts[0]),
              let month = number(parts[1]), (1...12).contains(month),
              let day = number(parts[2]), (1...31).contains(day)
        else { return nil }
        return self.day(year: year, month: month, day: day)
    }

    /// A whole number that is not negative and fits.
    private static func number(_ text: ScalarText) -> Int32? {
        NumberSyntax.index(text).flatMap { Int32(exactly: $0) }
    }

    /// The date of a day, as `2026-01-31`.
    static func text(ofDay day: Int32) -> String {
        let (year, month, day) = date(ofDay: day)
        return [
            padded(year, to: 4),
            padded(UInt32(bitPattern: month), to: 2),
            padded(UInt32(bitPattern: day), to: 2),
        ].joined(separator: "-")
    }

    /// The number of days that a duration such as `5d`, `2 w` or `1.5h` stands for.
    ///
    /// The last character that is no digit gives the unit; `m` is a month of 30 days.
    /// Without a known unit the number counts days. `nil` without a number.
    static func duration(_ text: String) -> Float? {
        var digits = ScalarText()
        var unit: Unicode.Scalar?
        for scalar in text.unicodeScalars {
            if NumberSyntax.isDigit(scalar) || scalar == "." {
                digits.append(scalar)
            } else if !scalar.isSpace {
                unit = scalar.asciiLowercased
            }
        }
        guard let number = NumberSyntax.float(digits) else { return nil }
        switch unit {
        case "w": return number * 7.0
        case "h": return number * (1.0 / 24.0)
        case "m": return number * 30.0
        case "y": return number * 365.0
        default: return number
        }
    }

    // MARK: - Arithmetic

    /// The days in an era, 400 years of the Gregorian calendar.
    private static let daysPerEra: Int32 = 146_097
    /// The days from the start of era 0, on 1 March of the year 0, to 1970-01-01.
    private static let daysBefore1970: Int32 = 719_468

    /// Years start on 1 March here, so that a leap day is the last day of one.
    private static func day(year: Int32, month: Int32, day: Int32) -> Int32 {
        let marchYear = month <= 2 ? year &- 1 : year
        let era = (marchYear >= 0 ? marchYear : marchYear &- 399) / 400
        let yearOfEra = marchYear &- era &* 400
        let dayOfYear = (153 * (month > 2 ? month - 3 : month + 9) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era &* daysPerEra &+ dayOfEra &- daysBefore1970
    }

    private static func date(ofDay day: Int32) -> (year: Int32, month: Int32, day: Int32) {
        let shifted = day &+ daysBefore1970
        let era = (shifted >= 0 ? shifted : shifted &- (daysPerEra - 1)) / daysPerEra
        let dayOfEra = shifted &- era &* daysPerEra
        let leapDays = dayOfEra / 1460 &- dayOfEra / 36_524 &+ dayOfEra / 146_096
        let yearOfEra = (dayOfEra &- leapDays) / 365
        let dayOfYear = dayOfEra &- (365 &* yearOfEra &+ yearOfEra / 4 &- yearOfEra / 100)
        let marchMonth = (5 &* dayOfYear &+ 2) / 153
        let dayOfMonth = dayOfYear &- (153 &* marchMonth &+ 2) / 5 &+ 1
        let month = marchMonth < 10 ? marchMonth &+ 3 : marchMonth &- 9
        let year = yearOfEra &+ era &* 400
        return (month <= 2 ? year &+ 1 : year, month, dayOfMonth)
    }

    /// `number` with zeros in front, `width` characters long with its sign.
    private static func padded(_ number: some BinaryInteger, to width: Int) -> String {
        let digits = String(number.magnitude)
        let sign = number < 0 ? "-" : ""
        return sign + String(repeating: "0", count: max(0, width - sign.count - digits.count)) + digits
    }
}
