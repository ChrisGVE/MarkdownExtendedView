// UnicodeWidthTables.swift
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

// DATA TABLE. The code point ranges are those of the Rust renderer, kept as they
// are even where Unicode says otherwise: they decide widths, hence the layout.

extension UnicodeWidth {

    /// Whether `scalar` is an ideograph, kana, hangul or fullwidth form.
    static func isCJKWide(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x1100...0x11FF,
             0x2E80...0xA4CF,
             0xA960...0xA97F,
             0xAC00...0xD7FF,
             0xF900...0xFAFF,
             0xFE10...0xFE1F,
             0xFE30...0xFE4F,
             0xFF01...0xFF60,
             0xFFE0...0xFFE6,
             0x20000...0x2FA1F,
             0x30000...0x323AF:
            return true
        default:
            return false
        }
    }

    /// Whether `scalar` is a picture that can start a cluster.
    static func isEmojiWide(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x2600...0x27BF, 0x1F000...0x1FAFF:
            return true
        default:
            return false
        }
    }

    /// Whether `scalar` only changes the picture before it: the zero width joiner,
    /// the enclosing keycap, a variation selector or a skin tone.
    static func isEmojiModifier(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x200D, 0x20E3, 0xFE00...0xFE0F, 0x1F3FB...0x1F3FF:
            return true
        default:
            return false
        }
    }

    /// Whether `scalar` is one of the letters that make a flag in pairs.
    static func isRegionalIndicator(_ scalar: Unicode.Scalar) -> Bool {
        (0x1F1E6...0x1F1FF).contains(scalar.value)
    }

    /// Whether `scalar` can start a keycap such as 1️⃣.
    static func isKeycapStarter(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "0"..."9", "#", "*":
            return true
        default:
            return false
        }
    }
}
