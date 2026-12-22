// FontError.swift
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

/// A reason for which the embedded font cannot be used.
enum FontError: Error, Equatable, Sendable {
    /// The constant that holds the font is not valid Base64.
    case undecodable
    /// The data does not start as a TrueType font does.
    case notTrueType
    /// The font lacks a table that measuring text needs.
    case missingTable(String)
    /// A table is truncated or holds a value the format forbids.
    case malformedTable(String)
    /// No Unicode character map of the font has a format the engine reads.
    case noUnicodeCharacterMap
}
