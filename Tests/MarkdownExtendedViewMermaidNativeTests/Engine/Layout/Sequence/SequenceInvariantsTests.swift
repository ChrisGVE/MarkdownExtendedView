// SequenceInvariantsTests.swift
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

import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// Checks sequence layouts and compares the reports with those of the Rust renderer: the
/// same rules, for the same parts, in the same order.
final class SequenceInvariantsTests: XCTestCase {

    func testReportsOfRecordedLayoutsMatchRust() throws {
        let recordings = try SequenceRecordings.load()
        for recording in recordings {
            let errors = try LayoutInvariants.validateLayoutInvariants(recording.layout.layout())
            XCTAssertEqual(errors.map(\.description), recording.errors, recording.name)
        }
        let reported = recordings.flatMap(\.errors)
        XCTAssertTrue(reported.contains { $0.contains(".label: sequence label overlaps lifeline '") })
    }

    func testReportsOfBrokenLayoutsMatchRust() throws {
        let recording = try SequenceRecordings.fixture("broken")
        let breaks = try XCTUnwrap(recording.breaks)
        XCTAssertGreaterThanOrEqual(breaks.count, 60)
        for entry in breaks {
            var layout = try recording.layout.layout()
            try put(XCTUnwrap(Float(entry.value)), at: entry.at, in: &layout)
            let errors = try LayoutInvariants.validateLayoutInvariants(layout)
            XCTAssertEqual(errors.map(\.description), entry.errors, "\(entry.at) \(entry.value)")
        }
        // Everything but a number that may be negative is reported.
        XCTAssertTrue(breaks.allSatisfy { $0.value == "-5" || !$0.errors.isEmpty })
    }

    private func put(_ value: Float, at place: String, in layout: inout Layout) throws {
        if place == "size.width" {
            layout.width = value
            return
        }
        if place == "anchor.x" {
            layout.edges[0].labelAnchor?.x = value
            return
        }
        guard case var .sequence(data) = layout.diagram else {
            return XCTFail("not a sequence diagram")
        }
        let places: [String: WritableKeyPath<SequenceData, Float>] = [
            "lifeline.x": \.lifelines[0].x, "lifeline.y1": \.lifelines[0].y1,
            "lifeline.y2": \.lifelines[0].y2, "footbox.width": \.footboxes[0].width,
            "footbox.label": \.footboxes[0].label.width, "box.height": \.boxes[0].height,
            "frame.x": \.frames[0].x, "frame.tab": \.frames[0].labelBox.width,
            "frame.label": \.frames[0].label.x, "frame.labelText": \.frames[0].label.text.width,
            "section.y": \.frames[0].sectionLabels[1].y,
            "section.text": \.frames[0].sectionLabels[1].text.height,
            "divider": \.frames[0].dividers[0], "note.width": \.notes[0].width,
            "note.label": \.notes[0].label.height, "activation.height": \.activations[0].height,
            "number.y": \.numbers[0].y,
        ]
        if place == "box.label" {
            data.boxes[0].label?.height = value
        } else {
            data[keyPath: try XCTUnwrap(places[place], place)] = value
        }
        layout.diagram = .sequence(data)
    }
}
