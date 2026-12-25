// PieErrorSVG.swift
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

/// Draws the picture that Mermaid shows in place of a faulty diagram: a bomb, a message
/// and the version of Mermaid.
///
/// The colours come from the rules in `SVGStyle.errorPicture`.
enum PieErrorSVG {
    static func drawing(of error: ErrorLayout) -> SVGMarkup {
        var markup: SVGMarkup = "<g>"
        let isMoved = error.iconScale != 1.0 || error.iconTx != 0.0 || error.iconTy != 0.0
        if isMoved {
            markup.append(
                """
                <g transform="translate(\(short: error.iconTx),\(short: error.iconTy)) \
                scale(\(short: error.iconScale))">
                """
            )
        }
        for outline in iconOutlines {
            markup.append("<path class=\"error-icon\" d=\"\(outline)\"/>")
        }
        if isMoved { markup.append("</g>") }
        markup.append(line(error.message, x: error.textX, y: error.textY, size: error.textSize))
        markup.append(line(
            "mermaid version \(error.version)", x: error.versionX, y: error.versionY, size: error.versionSize
        ))
        markup.append("</g>")
        return markup
    }

    private static func line(_ text: String, x: Float, y: Float, size: Float) -> SVGMarkup {
        """
        <text class="error-text" x="\(short: x)" y="\(short: y)" text-anchor="middle" \
        font-family="\(SVGTypeface.regular)" font-size="\(short: size)">\(text: text)</text>
        """
    }

    /// The parts of a bomb with a lit fuse.
    private static let iconOutlines: [StaticString] = [
        """
        m411.313,123.313c6.25-6.25 6.25-16.375 0-22.625s-16.375-6.25-22.625,0l-32,32-9.375,\
        9.375-20.688-20.688c-12.484-12.5-32.766-12.5-45.25,0l-16,16c-1.261,1.261-2.304,2.648-3.31,\
        4.051-21.739-8.561-45.324-13.426-70.065-13.426-105.867,0-192,86.133-192,192s86.133,192 192,192 \
        192-86.133 192-192c0-24.741-4.864-48.327-13.426-70.065 1.402-1.007 2.79-2.049 \
        4.051-3.31l16-16c12.5-12.492 12.5-32.758 0-45.25l-20.688-20.688 9.375-9.375 \
        32.001-31.999zm-219.313,100.687c-52.938,0-96,43.063-96,96 \
        0,8.836-7.164,16-16,16s-16-7.164-16-16c0-70.578 57.422-128 128-128 8.836,0 16,7.164 \
        16,16s-7.164,16-16,16z
        """,
        """
        m459.02,148.98c-6.25-6.25-16.375-6.25-22.625,0s-6.25,16.375 0,22.625l16,16c3.125,3.125 7.219,4.688 \
        11.313,4.688 4.094,0 8.188-1.563 11.313-4.688 6.25-6.25 6.25-16.375 0-22.625l-16.001-16z
        """,
        """
        m340.395,75.605c3.125,3.125 7.219,4.688 11.313,4.688 4.094,0 8.188-1.563 11.313-4.688 6.25-6.25 \
        6.25-16.375 0-22.625l-16-16c-6.25-6.25-16.375-6.25-22.625,0s-6.25,16.375 0,22.625l15.999,16z
        """,
        """
        m400,64c8.844,0 16-7.164 16-16v-32c0-8.836-7.156-16-16-16-8.844,0-16,7.164-16,16v32c0,8.836 \
        7.156,16 16,16z
        """,
        """
        m496,96.586h-32c-8.844,0-16,7.164-16,16 0,8.836 7.156,16 16,16h32c8.844,0 16-7.164 16-16 \
        0-8.836-7.156-16-16-16z
        """,
        """
        m436.98,75.605c3.125,3.125 7.219,4.688 11.313,4.688 4.094,0 8.188-1.563 \
        11.313-4.688l32-32c6.25-6.25 6.25-16.375 \
        0-22.625s-16.375-6.25-22.625,0l-32,32c-6.251,6.25-6.251,16.375-0.001,22.625z
        """,
    ]
}

private extension SVGMarkup.StringInterpolation {
    /// `value` with two decimals, or with none when it is nearly a whole number.
    mutating func appendInterpolation(short value: Float) {
        let isWhole = abs(value - value.rounded()) < 0.001
        appendInterpolation(value, isWhole ? .zero : .two)
    }
}
