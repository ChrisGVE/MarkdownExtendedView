// ConfigDefaultsTests.swift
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

/// Checks every default setting against the Rust renderer.
///
/// `rustDefaults` is the output of `serde_json::to_string_pretty` on
/// `LayoutConfig::default()`, less the sections `requirement`, `c4` and
/// `treemap`, which belong to diagram kinds the engine does not draw.
final class ConfigDefaultsTests: XCTestCase {

    func testLayoutDefaultsMatchRust() throws {
        let data = Data(Self.rustDefaults.utf8)
        let expected = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        try assertFields(of: LayoutConfig(), match: expected, path: "layout")
    }

    func testClassLabelLineHeightMatchesRust() {
        XCTAssertEqual(LayoutConfig().classLabelLineHeight, 1.2750001)
    }

    func testRenderDefaultsMatchRust() {
        XCTAssertEqual(RenderConfig(), RenderConfig(width: 1200, height: 800, background: "#FFFFFF"))
    }

    /// Compare the stored properties of `value` with a JSON object, both ways:
    /// a property missing on either side is a failure.
    private func assertFields(of value: Any, match expected: [String: Any], path: String) throws {
        let children = Mirror(reflecting: value).children
        let names = try children.map { try XCTUnwrap($0.label) }
        XCTAssertEqual(Set(names), Set(expected.keys.map(Self.camelCase)), path)
        for (key, json) in expected {
            guard let child = children.first(where: { $0.label == Self.camelCase(key) }) else { continue }
            try assertEqual(child.value, json, path: "\(path).\(key)")
        }
    }

    private func assertEqual(_ value: Any, _ json: Any, path: String) throws {
        switch value {
        case let value as Bool:
            XCTAssertEqual(value, json as? Bool, path)
        case let value as Int:
            XCTAssertEqual(value, json as? Int, path)
        case let value as Float:
            XCTAssertEqual(value, (json as? NSNumber)?.floatValue, path)
        case let value as String:
            XCTAssertEqual(value, json as? String, path)
        case let value as [String]:
            XCTAssertEqual(value, json as? [String], path)
        case let value as PieRenderMode:
            XCTAssertEqual(value == .chart ? "Chart" : "Error", json as? String, path)
        case let value as [FlowchartAutoSpacingBucket]:
            let buckets = try XCTUnwrap(json as? [[String: Any]], path)
            XCTAssertEqual(value.count, buckets.count, path)
            for (bucket, expected) in zip(value, buckets) {
                try assertFields(of: bucket, match: expected, path: path)
            }
        default:
            if json is NSNull {
                XCTAssertEqual(Mirror(reflecting: value).children.count, 0, "\(path) must be nil")
            } else {
                let object = try XCTUnwrap(json as? [String: Any], "\(path): unhandled type")
                try assertFields(of: value, match: object, path: path)
            }
        }
    }

    /// `min_nodes` → `minNodes`. A camel-case name is returned unchanged.
    private static func camelCase(_ name: String) -> String {
        let words = name.split(separator: "_")
        return words.dropFirst().reduce(String(words[0])) { $0 + $1.prefix(1).uppercased() + $1.dropFirst() }
    }

    private static let rustDefaults = """
    {
      "node_spacing": 50.0,
      "rank_spacing": 50.0,
      "node_padding_x": 30.0,
      "node_padding_y": 15.0,
      "label_line_height": 1.5,
      "max_label_width_chars": 22,
      "preferred_aspect_ratio": null,
      "fast_text_metrics": false,
      "mindmap": {
        "use_max_width": true,
        "padding": 9.853,
        "max_node_width": 200.0,
        "layout_algorithm": "cose-bilkent",
        "node_spacing": 50.0,
        "rank_spacing": 50.0,
        "node_spacing_multiplier": 1.0,
        "rank_spacing_multiplier": 1.07,
        "text_width_scale": 1.0,
        "rounded_padding": 15.0,
        "rect_padding": 10.0,
        "circle_padding": 10.271,
        "hexagon_padding_multiplier": 2.0,
        "default_corner_radius": 5.0,
        "edge_depth_base_width": 17.0,
        "edge_depth_step": -3.0,
        "divider_line_width": 3.0,
        "section_colors": [
          "hsl(240, 100%, 76.2745098039%)",
          "hsl(60, 100%, 73.5294117647%)",
          "hsl(80, 100%, 76.2745098039%)",
          "hsl(270, 100%, 76.2745098039%)",
          "hsl(300, 100%, 76.2745098039%)",
          "hsl(330, 100%, 76.2745098039%)",
          "hsl(0, 100%, 76.2745098039%)",
          "hsl(30, 100%, 76.2745098039%)",
          "hsl(90, 100%, 76.2745098039%)",
          "hsl(150, 100%, 76.2745098039%)",
          "hsl(180, 100%, 76.2745098039%)",
          "hsl(210, 100%, 76.2745098039%)"
        ],
        "section_label_colors": [
          "#ffffff",
          "black",
          "black",
          "#ffffff",
          "black",
          "black",
          "black",
          "black",
          "black",
          "black",
          "black",
          "black"
        ],
        "section_line_colors": [
          "hsl(60, 100%, 86.2745098039%)",
          "hsl(240, 100%, 83.5294117647%)",
          "hsl(260, 100%, 86.2745098039%)",
          "hsl(90, 100%, 86.2745098039%)",
          "hsl(120, 100%, 86.2745098039%)",
          "hsl(150, 100%, 86.2745098039%)",
          "hsl(180, 100%, 86.2745098039%)",
          "hsl(210, 100%, 86.2745098039%)",
          "hsl(270, 100%, 86.2745098039%)",
          "hsl(330, 100%, 86.2745098039%)",
          "hsl(0, 100%, 86.2745098039%)",
          "hsl(30, 100%, 86.2745098039%)"
        ],
        "root_fill": null,
        "root_text": null
      },
      "gitgraph": {
        "diagram_padding": 6.0,
        "title_top_margin": 22.0,
        "use_max_width": true,
        "main_branch_name": "main",
        "main_branch_order": 0.0,
        "show_commit_label": true,
        "show_branches": true,
        "rotate_commit_label": true,
        "parallel_commits": false,
        "commit_step": 34.0,
        "layout_offset": 8.0,
        "default_pos": 24.0,
        "branch_spacing": 40.0,
        "branch_spacing_rotate_extra": 32.0,
        "branch_label_rotate_extra": 24.0,
        "branch_label_translate_x": -16.0,
        "branch_label_bg_offset_x": 3.0,
        "branch_label_bg_offset_y": 6.0,
        "branch_label_bg_pad_x": 14.0,
        "branch_label_bg_pad_y": 3.0,
        "branch_label_text_offset_x": 10.0,
        "branch_label_text_offset_y": -1.0,
        "branch_label_tb_bg_offset_x": 8.0,
        "branch_label_tb_text_offset_x": 4.0,
        "branch_label_tb_offset_y": 0.0,
        "branch_label_bt_offset_y": 0.0,
        "branch_label_corner_radius": 4.0,
        "branch_label_font_size": 0.0,
        "branch_label_line_height": 1.54,
        "text_width_scale": 1.0,
        "commit_label_font_size": 10.0,
        "commit_label_line_height": 1.2,
        "commit_label_offset_y": 20.0,
        "commit_label_bg_offset_y": 10.5,
        "commit_label_padding": 1.5,
        "commit_label_bg_opacity": 0.5,
        "commit_label_rotate_angle": -45.0,
        "commit_label_rotate_translate_x_base": -6.0,
        "commit_label_rotate_translate_x_scale": 0.32,
        "commit_label_rotate_translate_x_width_offset": 8.0,
        "commit_label_rotate_translate_y_base": 8.0,
        "commit_label_rotate_translate_y_scale": 0.3,
        "commit_label_tb_text_extra": 12.0,
        "commit_label_tb_bg_extra": 16.0,
        "commit_label_tb_text_offset_y": -10.0,
        "commit_label_tb_bg_offset_y": -10.0,
        "tag_label_font_size": 10.0,
        "tag_label_line_height": 1.2,
        "tag_text_offset_y": 13.0,
        "tag_polygon_offset_y": 16.0,
        "tag_spacing_y": 16.0,
        "tag_padding_x": 3.0,
        "tag_padding_y": 1.5,
        "tag_hole_radius": 1.3,
        "tag_rotate_translate": 10.0,
        "tag_text_rotate_translate": 12.0,
        "tag_rotate_angle": 45.0,
        "tag_text_offset_x_tb": 4.0,
        "tag_text_offset_y_tb": 2.0,
        "arrow_reroute_radius": 8.0,
        "arrow_radius": 16.0,
        "lane_spacing": 8.0,
        "lane_max_depth": 5,
        "commit_radius": 8.0,
        "merge_radius_outer": 7.5,
        "merge_radius_inner": 5.0,
        "highlight_outer_size": 16.0,
        "highlight_inner_size": 10.0,
        "reverse_cross_size": 4.0,
        "reverse_stroke_width": 2.5,
        "cherry_pick_dot_radius": 2.2,
        "cherry_pick_dot_offset_x": 2.5,
        "cherry_pick_dot_offset_y": 1.6,
        "cherry_pick_stem_start_offset_y": 0.8,
        "cherry_pick_stem_end_offset_y": -4.0,
        "cherry_pick_stem_stroke_width": 0.8,
        "cherry_pick_accent_color": "#fff",
        "arrow_stroke_width": 6.0,
        "branch_stroke_width": 0.8,
        "branch_dasharray": "2"
      },
      "pie": {
        "render_mode": "Chart",
        "use_max_width": true,
        "text_position": 0.75,
        "height": 360.0,
        "margin": 28.0,
        "legend_rect_size": 14.0,
        "legend_spacing": 3.0,
        "legend_horizontal_multiplier": 10.0,
        "min_percent": 1.0,
        "error_message": "Syntax error in text",
        "error_version": "11.12.2",
        "error_viewbox_width": 2412.0,
        "error_viewbox_height": 512.0,
        "error_render_width": 512.0,
        "error_render_height": null,
        "error_text_x": 1440.0,
        "error_text_y": 250.0,
        "error_text_size": 150.0,
        "error_version_x": 1250.0,
        "error_version_y": 400.0,
        "error_version_size": 100.0,
        "icon_scale": 1.0,
        "icon_tx": 0.0,
        "icon_ty": 0.0
      },
      "flowchart": {
        "order_passes": 4,
        "port_pad_ratio": 0.2,
        "port_pad_min": 4.0,
        "port_pad_max": 30.0,
        "port_side_bias": 0.0,
        "auto_spacing": {
          "enabled": true,
          "minSpacing": 24.0,
          "densityThreshold": 1.5,
          "denseScaleFloor": 0.7,
          "buckets": [
            {
              "minNodes": 0,
              "scale": 1.0
            },
            {
              "minNodes": 50,
              "scale": 0.75
            },
            {
              "minNodes": 80,
              "scale": 0.6
            },
            {
              "minNodes": 120,
              "scale": 0.45
            },
            {
              "minNodes": 160,
              "scale": 0.3
            }
          ]
        },
        "routing": {
          "enableGridRouter": true,
          "gridCell": 16.0,
          "turnPenalty": 0.6,
          "occupancyWeight": 1.2,
          "maxSteps": 160000,
          "snapPortsToGrid": true
        },
        "objective": {
          "enabled": true,
          "maxAspectRatio": 9.0,
          "wrapMinGroups": 4,
          "wrapMainGapScale": 1.15,
          "wrapCrossGapScale": 1.35,
          "edgeRelaxPasses": 6,
          "edgeGapFloorRatio": 0.55,
          "edgeLabelWeight": 0.9,
          "endpointLabelWeight": 0.75,
          "backedgeCrossWeight": 0.65
        }
      },
      "timeline": {
        "direction": "LR"
      }
    }
    """
}
