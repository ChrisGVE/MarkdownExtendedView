// EmbeddedFont.swift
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

/// The font that every diagram is measured and drawn with.
///
/// It is a subset of DejaVu Sans that covers Basic Latin, Latin-1 Supplement and
/// common punctuation and symbols. Its bytes are part of the compiled code, so
/// reading it touches neither the file system nor the fonts of the system, and
/// text has the same width on every platform.
enum EmbeddedFont {
    /// Family name stored in the font.
    static let familyName = "DejaVu Sans"

    /// The bytes of the font file. Each call decodes them again.
    static func bytes() throws -> [UInt8] {
        guard let data = Data(base64Encoded: base64) else {
            throw FontError.undecodable
        }
        return [UInt8](data)
    }
}
