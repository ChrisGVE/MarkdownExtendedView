// InjectionFilter.swift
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

/// Removes the characters that could end an SVG attribute or a style rule from
/// text that a diagram's author supplies.
///
/// This is a list of refused characters, not of allowed ones, so colour syntax
/// such as `hsl(120deg 100% 50% / 0.5)` and class names in any script pass
/// unchanged. Built-in theme values are trusted and do not go through it.
enum InjectionFilter {
    /// Where the filtered value is written.
    enum Context {
        /// An XML attribute value.
        case attribute
        /// A property value inside an inline `<style>` element.
        case styleProperty
    }

    /// `value` without the characters that `context` refuses.
    static func strip(_ value: String, for context: Context) -> String {
        var kept = String.UnicodeScalarView()
        kept.append(contentsOf: value.unicodeScalars.filter { !isRefused($0, in: context) })
        return String(kept)
    }

    private static func isRefused(_ scalar: Unicode.Scalar, in context: Context) -> Bool {
        switch scalar {
        case "\"", "'", "<", ">", "\\", "`":
            return true
        case "{", ";", "}":
            return context == .styleProperty
        default:
            return scalar.properties.generalCategory == .control
        }
    }
}
