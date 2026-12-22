// TiledComparison.swift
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

import CoreGraphics
import Foundation
import ImageIO

/// Compares two images piece by piece with `PerceptualComparison`.
///
/// The limits of that comparison are shares of the whole picture. In a picture of
/// 400 by 300 pixels a label can already be missing without exceeding them. Here
/// every tile must stay within the same limits, so what counts as a difference does
/// not depend on the size of the picture around it.
enum TiledComparison {
    /// Tiles are at least this long and wide, and less than twice that. An image
    /// that is smaller is a single tile.
    static let tileLength = 64

    /// A description of the tiles that differ, or `nil` when the images match.
    static func mismatch(candidate: Data, reference: Data) -> String? {
        guard
            let candidateImage = image(candidate), let referenceImage = image(reference),
            candidateImage.width == referenceImage.width, candidateImage.height == referenceImage.height
        else {
            return PerceptualComparison.compare(candidate: candidate, reference: reference).describe
        }
        var differences: [String] = []
        var count = 0
        for rows in spans(of: candidateImage.height) {
            for columns in spans(of: candidateImage.width) {
                count += 1
                let area = CGRect(x: columns.lowerBound, y: rows.lowerBound, width: columns.count, height: rows.count)
                guard
                    let candidateTile = png(of: candidateImage, in: area),
                    let referenceTile = png(of: referenceImage, in: area)
                else { return "cannot cut a tile from the images" }
                // Equal pixels give equal files, and most tiles are equal.
                if candidateTile == referenceTile { continue }
                let result = PerceptualComparison.compare(candidate: candidateTile, reference: referenceTile)
                if !result.passed {
                    differences.append("x \(columns.lowerBound), y \(rows.lowerBound): \(result.describe)")
                }
            }
        }
        guard let first = differences.first else { return nil }
        return "\(differences.count) of \(count) tiles differ, first at \(first)"
    }

    /// `length` divided into spans of nearly equal size.
    private static func spans(of length: Int) -> [Range<Int>] {
        let count = max(length / tileLength, 1)
        return (0..<count).map { ($0 * length / count)..<(($0 + 1) * length / count) }
    }

    static func image(_ png: Data) -> CGImage? {
        CGImageSourceCreateWithData(png as CFData, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
    }

    /// The part of `image` inside `area`.
    static func png(of image: CGImage, in area: CGRect) -> Data? {
        image.cropping(to: area).flatMap { try? SVGRasterizer.encode($0) }
    }
}
