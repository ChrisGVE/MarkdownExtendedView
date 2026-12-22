// MermaidSyntaxError.swift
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

/// A mistake that a parser found without recording where.
///
/// `MermaidParser.parse` turns it into a `MermaidParseError`. The wording is that
/// of the Rust renderer.
struct MermaidSyntaxError: Error, Equatable {
    var message: String
}
