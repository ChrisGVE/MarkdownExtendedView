// CharWidthFactor.swift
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

// DATA TABLE. The factors were calibrated in the Rust renderer against the output
// of mermaid-cli, with its default fonts at 16 px.

/// Splits, wraps and measures the labels of a diagram.
///
/// Widths come from one of two sources: the glyphs of the embedded font, or a
/// table of calibrated factors that is used when `LayoutConfig.fastTextMetrics` is
/// set, and whenever the font is unusable.
enum LayoutText {

    /// The width of `scalar` in em.
    static func charWidthFactor(of scalar: Unicode.Scalar) -> Float {
        if scalar.isASCII {
            return asciiFactors[Int(scalar.value)]
        }
        return UnicodeWidth.isCJKWide(scalar) ? 1.0 : defaultFactor
    }

    /// The factor of characters that the table does not name.
    private static let defaultFactor: Float = 0.568

    /// Factors by ASCII code.
    private static let asciiFactors: [Float] = {
        var factors = [Float](repeating: defaultFactor, count: 128)
        for (characters, factor) in calibratedFactors {
            for byte in characters.utf8 {
                factors[Int(byte)] = factor
            }
        }
        return factors
    }()

    /// Each factor with the ASCII characters it applies to.
    private static let calibratedFactors: [(characters: String, factor: Float)] = [
        (" ", 0.306), ("\\.,:;|!()[]{}", 0.321), ("@#%&", 0.946),
        ("A", 0.652), ("B", 0.648), ("C", 0.734), ("D", 0.723), ("E", 0.594),
        ("F", 0.575), ("GH", 0.742), ("I", 0.272), ("J", 0.557), ("K", 0.648),
        ("L", 0.559), ("M", 0.903), ("N", 0.763), ("O", 0.754), ("P", 0.623),
        ("Q", 0.755), ("R", 0.637), ("S", 0.633), ("T", 0.599), ("U", 0.746),
        ("V", 0.661), ("W", 0.958), ("X", 0.655), ("Y", 0.646), ("Z", 0.621),
        ("a", 0.550), ("b", 0.603), ("c", 0.547), ("d", 0.609), ("e", 0.570),
        ("f", 0.340), ("gh", 0.600), ("i", 0.235), ("j", 0.227), ("k", 0.522),
        ("l", 0.239), ("m", 0.867), ("n", 0.585), ("o", 0.574), ("p", 0.595),
        ("q", 0.585), ("r", 0.364), ("s", 0.523), ("t", 0.305), ("u", 0.585),
        ("v", 0.545), ("w", 0.811), ("x", 0.538), ("y", 0.556), ("z", 0.550),
        ("0", 0.613), ("1", 0.396), ("2", 0.609), ("3", 0.597), ("4", 0.614),
        ("5", 0.586), ("6", 0.608), ("7", 0.559), ("8", 0.611), ("9", 0.595),
    ]
}
