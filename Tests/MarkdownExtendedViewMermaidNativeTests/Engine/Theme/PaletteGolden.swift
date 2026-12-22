// PaletteGolden.swift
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

// Data table: one line per entry, so its length is that of the data.

/// `serde_json::to_string_pretty` of the two palettes of the Rust renderer.
enum PaletteGolden {
    static let modern = #"""
    {
      "font_family": "Inter, ui-sans-serif, system-ui, -apple-system, \"Segoe UI\", \"DejaVu Sans\", \"Liberation Sans\", sans-serif, \"Noto Color Emoji\", \"Apple Color Emoji\", \"Segoe UI Emoji\"",
      "font_size": 14.0,
      "primary_color": "#F8FAFC",
      "primary_text_color": "#0F172A",
      "primary_border_color": "#94A3B8",
      "line_color": "#64748B",
      "secondary_color": "#E2E8F0",
      "tertiary_color": "#FFFFFF",
      "edge_label_background": "#FFFFFF",
      "cluster_background": "#F1F5F9",
      "cluster_border": "#CBD5E1",
      "background": "#FFFFFF",
      "sequence_actor_fill": "#F8FAFC",
      "sequence_actor_border": "#94A3B8",
      "sequence_actor_line": "#64748B",
      "sequence_note_fill": "#FFF7ED",
      "sequence_note_border": "#FDBA74",
      "sequence_activation_fill": "#E2E8F0",
      "sequence_activation_border": "#94A3B8",
      "text_color": "#0F172A",
      "git_colors": [
        "hsl(240, 100%, 46.2745098039%)",
        "hsl(60, 100%, 43.5294117647%)",
        "hsl(80, 100%, 46.2745098039%)",
        "hsl(210, 100%, 46.2745098039%)",
        "hsl(180, 100%, 46.2745098039%)",
        "hsl(150, 100%, 46.2745098039%)",
        "hsl(300, 100%, 46.2745098039%)",
        "hsl(0, 100%, 46.2745098039%)"
      ],
      "git_inv_colors": [
        "hsl(60, 100%, 3.7254901961%)",
        "rgb(0, 0, 160.5)",
        "rgb(48.8333333334, 0, 146.5000000001)",
        "rgb(146.5000000001, 73.2500000001, 0)",
        "rgb(146.5000000001, 0, 0)",
        "rgb(146.5000000001, 0, 73.2500000001)",
        "rgb(0, 146.5000000001, 0)",
        "rgb(0, 146.5000000001, 146.5000000001)"
      ],
      "git_branch_label_colors": [
        "#ffffff",
        "black",
        "black",
        "#ffffff",
        "black",
        "black",
        "black",
        "black"
      ],
      "git_commit_label_color": "#000021",
      "git_commit_label_background": "#ffffde",
      "git_tag_label_color": "#131300",
      "git_tag_label_background": "#ECECFF",
      "git_tag_label_border": "hsl(240, 60%, 86.2745098039%)",
      "pie_colors": [
        "#F8FAFC",
        "#E2E8F0",
        "#FFFFFF",
        "hsl(210.0000000000, 40.0000000000%, 88.0392150879%)",
        "hsl(214.2857055664, 31.8181819916%, 81.3725509644%)",
        "hsl(0.0000000000, 0.0000000000%, 90.0000000000%)",
        "hsl(270.0000000000, 40.0000000000%, 88.0392150879%)",
        "hsl(150.0000000000, 40.0000000000%, 88.0392150879%)",
        "hsl(330.0000000000, 40.0000000000%, 98.0392150879%)",
        "hsl(270.0000000000, 40.0000000000%, 78.0392150879%)",
        "hsl(150.0000000000, 40.0000000000%, 78.0392150879%)",
        "hsl(330.0000000000, 40.0000000000%, 88.0392150879%)"
      ],
      "pie_title_text_size": 25.0,
      "pie_title_text_color": "#0F172A",
      "pie_section_text_size": 17.0,
      "pie_section_text_color": "#0F172A",
      "pie_legend_text_size": 17.0,
      "pie_legend_text_color": "#0F172A",
      "pie_stroke_color": "#334155",
      "pie_stroke_width": 1.6,
      "pie_outer_stroke_width": 1.6,
      "pie_outer_stroke_color": "#CBD5E1",
      "pie_opacity": 0.85
    }
    """#

    static let mermaidDefault = #"""
    {
      "font_family": "'trebuchet ms', verdana, arial, \"DejaVu Sans\", \"Liberation Sans\", sans-serif, \"Noto Color Emoji\", \"Apple Color Emoji\", \"Segoe UI Emoji\"",
      "font_size": 16.0,
      "primary_color": "#ECECFF",
      "primary_text_color": "#333333",
      "primary_border_color": "#7B88A8",
      "line_color": "#2F3B4D",
      "secondary_color": "#FFFFDE",
      "tertiary_color": "#ECECFF",
      "edge_label_background": "rgba(248,250,252, 0.92)",
      "cluster_background": "#FFFFDE",
      "cluster_border": "#AAAA33",
      "background": "#FFFFFF",
      "sequence_actor_fill": "#EAEAEA",
      "sequence_actor_border": "#666666",
      "sequence_actor_line": "#999999",
      "sequence_note_fill": "#FFF5AD",
      "sequence_note_border": "#AAAA33",
      "sequence_activation_fill": "#F4F4F4",
      "sequence_activation_border": "#666666",
      "text_color": "#333",
      "git_colors": [
        "hsl(240, 100%, 46.2745098039%)",
        "hsl(60, 100%, 43.5294117647%)",
        "hsl(80, 100%, 46.2745098039%)",
        "hsl(210, 100%, 46.2745098039%)",
        "hsl(180, 100%, 46.2745098039%)",
        "hsl(150, 100%, 46.2745098039%)",
        "hsl(300, 100%, 46.2745098039%)",
        "hsl(0, 100%, 46.2745098039%)"
      ],
      "git_inv_colors": [
        "hsl(60, 100%, 3.7254901961%)",
        "rgb(0, 0, 160.5)",
        "rgb(48.8333333334, 0, 146.5000000001)",
        "rgb(146.5000000001, 73.2500000001, 0)",
        "rgb(146.5000000001, 0, 0)",
        "rgb(146.5000000001, 0, 73.2500000001)",
        "rgb(0, 146.5000000001, 0)",
        "rgb(0, 146.5000000001, 146.5000000001)"
      ],
      "git_branch_label_colors": [
        "#ffffff",
        "black",
        "black",
        "#ffffff",
        "black",
        "black",
        "black",
        "black"
      ],
      "git_commit_label_color": "#000021",
      "git_commit_label_background": "#ffffde",
      "git_tag_label_color": "#131300",
      "git_tag_label_background": "#ECECFF",
      "git_tag_label_border": "hsl(240, 60%, 86.2745098039%)",
      "pie_colors": [
        "#ECECFF",
        "#FFFFDE",
        "#ECECFF",
        "hsl(240.0000000000, 99.9999237061%, 86.2745056152%)",
        "hsl(60.0000000000, 100.0000000000%, 83.5294189453%)",
        "hsl(240.0000000000, 99.9999237061%, 86.2745056152%)",
        "hsl(300.0000000000, 99.9999237061%, 86.2745056152%)",
        "hsl(180.0000000000, 99.9999237061%, 86.2745056152%)",
        "hsl(0.0000000000, 99.9999237061%, 96.2745056152%)",
        "hsl(300.0000000000, 99.9999237061%, 76.2745056152%)",
        "hsl(180.0000000000, 99.9999237061%, 76.2745056152%)",
        "hsl(0.0000000000, 99.9999237061%, 86.2745056152%)"
      ],
      "pie_title_text_size": 25.0,
      "pie_title_text_color": "#333",
      "pie_section_text_size": 17.0,
      "pie_section_text_color": "#333",
      "pie_legend_text_size": 17.0,
      "pie_legend_text_color": "#333",
      "pie_stroke_color": "#000000",
      "pie_stroke_width": 2.0,
      "pie_outer_stroke_width": 2.0,
      "pie_outer_stroke_color": "#000000",
      "pie_opacity": 0.7
    }
    """#
}
