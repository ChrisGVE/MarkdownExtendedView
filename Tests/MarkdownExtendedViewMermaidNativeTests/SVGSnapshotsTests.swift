// SVGSnapshotsTests.swift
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

import SwiftUI
import XCTest

/// Shows that the comparison notices the kinds of mistakes it is there for.
///
/// The picture has the size of an ordinary diagram and each mistake touches a small
/// part of it. The references are written to a temporary folder from the unchanged
/// picture.
final class SVGSnapshotsTests: XCTestCase {
    private var folder = FileManager.default.temporaryDirectory

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("SVGSnapshotsTests-\(UUID().uuidString)", isDirectory: true)
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
    }

    func testUnchangedPictureMatches() async throws {
        try await record(picture())
        let mismatches = try await compare(picture())
        XCTAssertEqual(mismatches, [])
    }

    func testChangedColourIsDetected() async throws {
        try await assertDetected(picture(fill: "#dbeafe"))
    }

    func testMovedShapeIsDetected() async throws {
        try await assertDetected(picture(x: 62))
    }

    func testMissingLabelIsDetected() async throws {
        try await assertDetected(picture(label: ""))
    }

    func testChangedLabelIsDetected() async throws {
        try await assertDetected(picture(label: "Stop"))
    }

    /// The reason for comparing tiles: as a whole the two pictures are close enough.
    func testMissingLabelIsTooSmallForTheWholePicture() async throws {
        let images = try await SVGRasterizer.pngs(of: [picture(), picture(label: "")].map {
            SVGRasterizer.Request(svg: $0.svg, width: $0.width, height: $0.height)
        })
        XCTAssertTrue(PerceptualComparison.compare(candidate: images[1], reference: images[0]).passed)
        XCTAssertNotNil(TiledComparison.mismatch(candidate: images[1], reference: images[0]))
    }

    func testDifferentSizeIsDetected() async throws {
        try await record(picture())
        var smaller = picture()
        smaller = SVGSnapshots.Fixture(name: smaller.name, svg: smaller.svg, width: 799, height: 600)
        let mismatches = try await compare(smaller)
        XCTAssertEqual(mismatches.count, 2)
        XCTAssertTrue(mismatches.allSatisfy { $0.contains("dimension mismatch") }, "\(mismatches)")
    }

    func testMissingReferenceIsReported() async throws {
        let mismatches = try await compare(picture())
        XCTAssertEqual(mismatches, ["box_light.png: no reference image", "box_dark.png: no reference image"])
    }

    func testRecordsOnlyWhenAskedAndNeverOnABuildServer() {
        func isRecording(_ environment: [String: String]) -> Bool {
            SVGSnapshots(folder: folder, environment: environment).isRecording
        }
        XCTAssertFalse(isRecording([:]))
        XCTAssertFalse(isRecording(["MEV_RECORD_SNAPSHOTS": "0"]))
        XCTAssertFalse(isRecording(["MEV_RECORD_SNAPSHOTS": "1", "CI": "true"]))
        XCTAssertFalse(isRecording(["MEV_RECORD_SNAPSHOTS": "1", "CI": ""]))
        #if DEBUG
        XCTAssertTrue(isRecording(["MEV_RECORD_SNAPSHOTS": "1"]))
        #else
        XCTAssertFalse(isRecording(["MEV_RECORD_SNAPSHOTS": "1"]))
        #endif
    }

    // MARK: - Drawing

    func testImageHasTheRequestedSize() async throws {
        let request = SVGRasterizer.Request(svg: picture().svg, width: 201, height: 77)
        let png = try await SVGRasterizer.png(of: request)
        let bitmap = try XCTUnwrap(PerceptualComparison.decode(png))
        XCTAssertEqual([bitmap.width, bitmap.height], [201, 77])
    }

    func testAppearanceChangesWhatIsBehindTheDocument() async throws {
        let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 8 8\"/>"
        let images = try await SVGRasterizer.pngs(of: [.light, .dark].map {
            SVGRasterizer.Request(svg: svg, width: 8, height: 8, colorScheme: $0)
        })
        XCTAssertFalse(PerceptualComparison.compare(candidate: images[0], reference: images[1]).passed)
    }

    func testImagesKeepTheOrderOfTheRequests() async throws {
        let widths = Array(10..<60)
        let images = try await SVGRasterizer.pngs(of: widths.map {
            SVGRasterizer.Request(svg: picture().svg, width: $0, height: 10)
        })
        XCTAssertEqual(images.map { PerceptualComparison.decode($0)?.width }, widths)
    }

    func testUnreadableDocumentIsAnError() async throws {
        do {
            _ = try await SVGRasterizer.png(of: SVGRasterizer.Request(svg: "no markup", width: 8, height: 8))
            XCTFail("expected an error")
        } catch {
            XCTAssertEqual(error as? SVGRasterizer.Failure, .unreadableDocument)
        }
    }

    // MARK: - Helpers

    /// A labelled box in a mostly empty picture.
    private func picture(x: Int = 60, fill: String = "#fee2e2", label: String = "Start") -> SVGSnapshots.Fixture {
        let svg = """
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 600">\
            <rect x="0" y="0" width="800" height="600" fill="#ffffff"/>\
            <rect x="\(x)" y="50" width="120" height="60" rx="6" ry="6" fill="\(fill)" stroke="#334155"/>\
            <text x="120" y="85" text-anchor="middle" font-size="16" fill="#0f172a">\(label)</text></svg>
            """
        return SVGSnapshots.Fixture(name: "box", svg: svg, width: 800, height: 600)
    }

    private func record(_ fixture: SVGSnapshots.Fixture) async throws {
        let recorder = SVGSnapshots(folder: folder, environment: ["MEV_RECORD_SNAPSHOTS": "1"])
        try XCTSkipUnless(recorder.isRecording, "references can only be written in a debug build")
        let mismatches = try await recorder.mismatches(in: [fixture])
        XCTAssertEqual(mismatches, [])
    }

    private func compare(_ fixture: SVGSnapshots.Fixture) async throws -> [String] {
        try await SVGSnapshots(folder: folder, environment: [:]).mismatches(in: [fixture])
    }

    private func assertDetected(_ changed: SVGSnapshots.Fixture, line: UInt = #line) async throws {
        try await record(picture())
        let mismatches = try await compare(changed)
        XCTAssertEqual(mismatches.count, 2, "\(mismatches)", line: line)
        XCTAssertTrue(mismatches.allSatisfy { $0.contains("below tolerance") }, "\(mismatches)", line: line)
    }
}
