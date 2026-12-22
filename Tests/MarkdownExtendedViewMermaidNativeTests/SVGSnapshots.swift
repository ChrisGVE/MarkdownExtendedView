// SVGSnapshots.swift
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
import SwiftUI

/// Compares drawn SVG documents with reference images on disk.
///
/// A document `name` has the references `name_light.png` and `name_dark.png`. A
/// reference shows what somebody has looked at and found right, so it is only
/// written on request: in a debug build, with `MEV_RECORD_SNAPSHOTS=1` set by hand,
/// and never on a build server.
struct SVGSnapshots {
    /// A document with its name and its size in pixels.
    struct Fixture: Sendable {
        let name: String
        let svg: String
        let width: Int
        let height: Int
    }

    /// Where the reference images are.
    let folder: URL
    var environment = ProcessInfo.processInfo.environment

    var isRecording: Bool {
        #if DEBUG
        return environment["MEV_RECORD_SNAPSHOTS"] == "1" && environment["CI"] == nil
        #else
        return false
        #endif
    }

    /// Draw every fixture in light and dark and compare it with its reference.
    ///
    /// Returns one line for each image that differs or has no reference. When
    /// recording, the images are written and nothing is compared.
    func mismatches(in fixtures: [Fixture]) async throws -> [String] {
        let schemes: [(ColorScheme, String)] = [(.light, "light"), (.dark, "dark")]
        let cases = fixtures.flatMap { fixture in
            schemes.map { scheme, suffix in
                (
                    file: "\(fixture.name)_\(suffix).png",
                    request: SVGRasterizer.Request(
                        svg: fixture.svg, width: fixture.width, height: fixture.height, colorScheme: scheme
                    )
                )
            }
        }
        let images = try await SVGRasterizer.pngs(of: cases.map(\.request))

        if isRecording {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for (item, image) in zip(cases, images) {
                try image.write(to: folder.appendingPathComponent(item.file))
            }
            return []
        }
        return zip(cases, images).compactMap { item, image in
            guard let reference = try? Data(contentsOf: folder.appendingPathComponent(item.file)) else {
                return "\(item.file): no reference image"
            }
            let mismatch = TiledComparison.mismatch(candidate: image, reference: reference)
            return mismatch.map { "\(item.file): \($0)" }
        }
    }
}
