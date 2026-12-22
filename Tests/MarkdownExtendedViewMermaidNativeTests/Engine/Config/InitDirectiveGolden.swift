// InitDirectiveGolden.swift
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

/// Directives applied by `merge_init_config` of the Rust renderer.
enum InitDirectiveGolden {
    /// Each line is a JSON object: the palette the settings start from, the text
    /// of the directive, and every setting whose value differs afterwards. The
    /// comparison covers all settings, so one that is not listed did not change.
    static let cases = #"""
    {"base":"mermaid","changes":{"layout.mindmap.layout_algorithm":"tidy-tree"},"directive":"{\"mindmap\": {\"layoutAlgorithm\": \"tidy-tree\"}}"}
    {"base":"mermaid","changes":{"layout.mindmap.layout_algorithm":"lr-tree"},"directive":"{\"mindmap\": {\"layoutAlgorithm\": \"lr-tree\"}}"}
    {"base":"mermaid","changes":{"theme.cluster_background":"#F1F5F9","theme.cluster_border":"#CBD5E1","theme.edge_label_background":"#FFFFFF","theme.font_family":"Inter, ui-sans-serif, system-ui, -apple-system, \"Segoe UI\", \"DejaVu Sans\", \"Liberation Sans\", sans-serif, \"Noto Color Emoji\", \"Apple Color Emoji\", \"Segoe UI Emoji\"","theme.font_size":"14","theme.line_color":"#64748B","theme.pie_colors.0":"#F8FAFC","theme.pie_colors.1":"#E2E8F0","theme.pie_colors.10":"hsl(150.0000000000, 40.0000000000%, 78.0392150879%)","theme.pie_colors.11":"hsl(330.0000000000, 40.0000000000%, 88.0392150879%)","theme.pie_colors.2":"#FFFFFF","theme.pie_colors.3":"hsl(210.0000000000, 40.0000000000%, 88.0392150879%)","theme.pie_colors.4":"hsl(214.2857055664, 31.8181819916%, 81.3725509644%)","theme.pie_colors.5":"hsl(0.0000000000, 0.0000000000%, 90.0000000000%)","theme.pie_colors.6":"hsl(270.0000000000, 40.0000000000%, 88.0392150879%)","theme.pie_colors.7":"hsl(150.0000000000, 40.0000000000%, 88.0392150879%)","theme.pie_colors.8":"hsl(330.0000000000, 40.0000000000%, 98.0392150879%)","theme.pie_colors.9":"hsl(270.0000000000, 40.0000000000%, 78.0392150879%)","theme.pie_legend_text_color":"#0F172A","theme.pie_opacity":"0.85","theme.pie_outer_stroke_color":"#CBD5E1","theme.pie_outer_stroke_width":"1.6","theme.pie_section_text_color":"#0F172A","theme.pie_stroke_color":"#334155","theme.pie_stroke_width":"1.6","theme.pie_title_text_color":"#0F172A","theme.primary_border_color":"#94A3B8","theme.primary_color":"#F8FAFC","theme.primary_text_color":"#0F172A","theme.secondary_color":"#E2E8F0","theme.sequence_activation_border":"#94A3B8","theme.sequence_activation_fill":"#E2E8F0","theme.sequence_actor_border":"#94A3B8","theme.sequence_actor_fill":"#F8FAFC","theme.sequence_actor_line":"#64748B","theme.sequence_note_border":"#FDBA74","theme.sequence_note_fill":"#FFF7ED","theme.tertiary_color":"#FFFFFF","theme.text_color":"#0F172A"},"directive":"{\"theme\": \"modern\"}"}
    {"base":"modern","changes":{},"directive":"{\"theme\": \"modern\"}"}
    {"base":"modern","changes":{"theme.cluster_background":"#FFFFDE","theme.cluster_border":"#AAAA33","theme.edge_label_background":"rgba(248,250,252, 0.92)","theme.font_family":"'trebuchet ms', verdana, arial, \"DejaVu Sans\", \"Liberation Sans\", sans-serif, \"Noto Color Emoji\", \"Apple Color Emoji\", \"Segoe UI Emoji\"","theme.font_size":"16","theme.line_color":"#2F3B4D","theme.pie_colors.0":"#ECECFF","theme.pie_colors.1":"#FFFFDE","theme.pie_colors.10":"hsl(180.0000000000, 99.9999237061%, 76.2745056152%)","theme.pie_colors.11":"hsl(0.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.2":"#ECECFF","theme.pie_colors.3":"hsl(240.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.4":"hsl(60.0000000000, 100.0000000000%, 83.5294189453%)","theme.pie_colors.5":"hsl(240.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.6":"hsl(300.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.7":"hsl(180.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.8":"hsl(0.0000000000, 99.9999237061%, 96.2745056152%)","theme.pie_colors.9":"hsl(300.0000000000, 99.9999237061%, 76.2745056152%)","theme.pie_legend_text_color":"#333","theme.pie_opacity":"0.7","theme.pie_outer_stroke_color":"#000000","theme.pie_outer_stroke_width":"2","theme.pie_section_text_color":"#333","theme.pie_stroke_color":"#000000","theme.pie_stroke_width":"2","theme.pie_title_text_color":"#333","theme.primary_border_color":"#7B88A8","theme.primary_color":"#ECECFF","theme.primary_text_color":"#333333","theme.secondary_color":"#FFFFDE","theme.sequence_activation_border":"#666666","theme.sequence_activation_fill":"#F4F4F4","theme.sequence_actor_border":"#666666","theme.sequence_actor_fill":"#EAEAEA","theme.sequence_actor_line":"#999999","theme.sequence_note_border":"#AAAA33","theme.sequence_note_fill":"#FFF5AD","theme.tertiary_color":"#ECECFF","theme.text_color":"#333"},"directive":"{\"theme\": \"base\"}"}
    {"base":"modern","changes":{"theme.cluster_background":"#FFFFDE","theme.cluster_border":"#AAAA33","theme.edge_label_background":"rgba(248,250,252, 0.92)","theme.font_family":"'trebuchet ms', verdana, arial, \"DejaVu Sans\", \"Liberation Sans\", sans-serif, \"Noto Color Emoji\", \"Apple Color Emoji\", \"Segoe UI Emoji\"","theme.font_size":"16","theme.line_color":"#2F3B4D","theme.pie_colors.0":"#ECECFF","theme.pie_colors.1":"#FFFFDE","theme.pie_colors.10":"hsl(180.0000000000, 99.9999237061%, 76.2745056152%)","theme.pie_colors.11":"hsl(0.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.2":"#ECECFF","theme.pie_colors.3":"hsl(240.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.4":"hsl(60.0000000000, 100.0000000000%, 83.5294189453%)","theme.pie_colors.5":"hsl(240.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.6":"hsl(300.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.7":"hsl(180.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.8":"hsl(0.0000000000, 99.9999237061%, 96.2745056152%)","theme.pie_colors.9":"hsl(300.0000000000, 99.9999237061%, 76.2745056152%)","theme.pie_legend_text_color":"#333","theme.pie_opacity":"0.7","theme.pie_outer_stroke_color":"#000000","theme.pie_outer_stroke_width":"2","theme.pie_section_text_color":"#333","theme.pie_stroke_color":"#000000","theme.pie_stroke_width":"2","theme.pie_title_text_color":"#333","theme.primary_border_color":"#7B88A8","theme.primary_color":"#ECECFF","theme.primary_text_color":"#333333","theme.secondary_color":"#FFFFDE","theme.sequence_activation_border":"#666666","theme.sequence_activation_fill":"#F4F4F4","theme.sequence_actor_border":"#666666","theme.sequence_actor_fill":"#EAEAEA","theme.sequence_actor_line":"#999999","theme.sequence_note_border":"#AAAA33","theme.sequence_note_fill":"#FFF5AD","theme.tertiary_color":"#ECECFF","theme.text_color":"#333"},"directive":"{\"theme\": \"default\"}"}
    {"base":"modern","changes":{"theme.cluster_background":"#FFFFDE","theme.cluster_border":"#AAAA33","theme.edge_label_background":"rgba(248,250,252, 0.92)","theme.font_family":"'trebuchet ms', verdana, arial, \"DejaVu Sans\", \"Liberation Sans\", sans-serif, \"Noto Color Emoji\", \"Apple Color Emoji\", \"Segoe UI Emoji\"","theme.font_size":"16","theme.line_color":"#2F3B4D","theme.pie_colors.0":"#ECECFF","theme.pie_colors.1":"#FFFFDE","theme.pie_colors.10":"hsl(180.0000000000, 99.9999237061%, 76.2745056152%)","theme.pie_colors.11":"hsl(0.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.2":"#ECECFF","theme.pie_colors.3":"hsl(240.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.4":"hsl(60.0000000000, 100.0000000000%, 83.5294189453%)","theme.pie_colors.5":"hsl(240.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.6":"hsl(300.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.7":"hsl(180.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.8":"hsl(0.0000000000, 99.9999237061%, 96.2745056152%)","theme.pie_colors.9":"hsl(300.0000000000, 99.9999237061%, 76.2745056152%)","theme.pie_legend_text_color":"#333","theme.pie_opacity":"0.7","theme.pie_outer_stroke_color":"#000000","theme.pie_outer_stroke_width":"2","theme.pie_section_text_color":"#333","theme.pie_stroke_color":"#000000","theme.pie_stroke_width":"2","theme.pie_title_text_color":"#333","theme.primary_border_color":"#7B88A8","theme.primary_color":"#ECECFF","theme.primary_text_color":"#333333","theme.secondary_color":"#FFFFDE","theme.sequence_activation_border":"#666666","theme.sequence_activation_fill":"#F4F4F4","theme.sequence_actor_border":"#666666","theme.sequence_actor_fill":"#EAEAEA","theme.sequence_actor_line":"#999999","theme.sequence_note_border":"#AAAA33","theme.sequence_note_fill":"#FFF5AD","theme.tertiary_color":"#ECECFF","theme.text_color":"#333"},"directive":"{\"theme\": \"mermaid\"}"}
    {"base":"modern","changes":{},"directive":"{\"theme\": \"dark\"}"}
    {"base":"modern","changes":{},"directive":"{\"theme\": \"Base\"}"}
    {"base":"modern","changes":{},"directive":"{\"theme\": \" base\"}"}
    {"base":"modern","changes":{},"directive":"{\"theme\": \"\"}"}
    {"base":"modern","changes":{},"directive":"{\"theme\": 1}"}
    {"base":"modern","changes":{},"directive":"{\"theme\": null}"}
    {"base":"modern","changes":{},"directive":"{\"theme\": [\"base\"]}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"1.7777778","theme.cluster_background":"#F8FAFF","theme.cluster_border":"#C7D2E5","theme.edge_label_background":"#FFFFFF","theme.font_family":"Inter, system-ui, sans-serif","theme.font_size":"13","theme.git_tag_label_border":"#C7D2E5","theme.line_color":"#7A8AA6","theme.primary_border_color":"#C7D2E5","theme.primary_color":"#F8FAFF","theme.primary_text_color":"#1C2430","theme.secondary_color":"#F0F4FF","theme.tertiary_color":"#E8EEFF"},"directive":"{\"themeVariables\": {\"primaryColor\": \"#F8FAFF\", \"primaryTextColor\": \"#1C2430\", \"primaryBorderColor\": \"#C7D2E5\", \"lineColor\": \"#7A8AA6\", \"secondaryColor\": \"#F0F4FF\", \"tertiaryColor\": \"#E8EEFF\", \"edgeLabelBackground\": \"#FFFFFF\", \"clusterBkg\": \"#F8FAFF\", \"clusterBorder\": \"#C7D2E5\", \"background\": \"#FFFFFF\", \"fontFamily\": \"Inter, system-ui, sans-serif\", \"fontSize\": 13}, \"preferredAspectRatio\": \"16:9\", \"flowchart\": {\"nodeSpacing\": 50, \"rankSpacing\": 50}}"}
    {"base":"mermaid","changes":{"layout.flowchart.port_pad_max":"12"},"directive":"{\"flowchart\": {\"orderPasses\": 4, \"portPadRatio\": 0.2, \"portPadMin\": 4, \"portPadMax\": 12, \"portSideBias\": 0.0}}"}
    {"base":"mermaid","changes":{"layout.node_spacing":"40","layout.rank_spacing":"80","theme.cluster_background":"#F1F5F9","theme.cluster_border":"#CBD5E1","theme.edge_label_background":"#FFFFFF","theme.font_family":"Inter, ui-sans-serif, system-ui, -apple-system, Segoe UI","theme.font_size":"14","theme.git_tag_label_border":"#94A3B8","theme.line_color":"#64748B","theme.pie_colors.0":"#F8FAFC","theme.pie_colors.1":"#E2E8F0","theme.pie_colors.10":"hsl(150.0000000000, 40.0000000000%, 78.0392150879%)","theme.pie_colors.11":"hsl(330.0000000000, 40.0000000000%, 88.0392150879%)","theme.pie_colors.2":"#FFFFFF","theme.pie_colors.3":"hsl(210.0000000000, 40.0000000000%, 88.0392150879%)","theme.pie_colors.4":"hsl(214.2857055664, 31.8181819916%, 81.3725509644%)","theme.pie_colors.5":"hsl(0.0000000000, 0.0000000000%, 90.0000000000%)","theme.pie_colors.6":"hsl(270.0000000000, 40.0000000000%, 88.0392150879%)","theme.pie_colors.7":"hsl(150.0000000000, 40.0000000000%, 88.0392150879%)","theme.pie_colors.8":"hsl(330.0000000000, 40.0000000000%, 98.0392150879%)","theme.pie_colors.9":"hsl(270.0000000000, 40.0000000000%, 78.0392150879%)","theme.pie_legend_text_color":"#0F172A","theme.pie_opacity":"0.85","theme.pie_outer_stroke_color":"#CBD5E1","theme.pie_outer_stroke_width":"1.6","theme.pie_section_text_color":"#0F172A","theme.pie_stroke_color":"#334155","theme.pie_stroke_width":"1.6","theme.pie_title_text_color":"#0F172A","theme.primary_border_color":"#94A3B8","theme.primary_color":"#F8FAFC","theme.primary_text_color":"#0F172A","theme.secondary_color":"#E2E8F0","theme.sequence_activation_border":"#94A3B8","theme.sequence_activation_fill":"#E2E8F0","theme.sequence_actor_border":"#94A3B8","theme.sequence_actor_fill":"#F8FAFC","theme.sequence_actor_line":"#64748B","theme.sequence_note_border":"#FDBA74","theme.sequence_note_fill":"#FFF7ED","theme.tertiary_color":"#FFFFFF","theme.text_color":"#0F172A"},"directive":"{\"theme\": \"modern\", \"themeVariables\": {\"fontFamily\": \"Inter, ui-sans-serif, system-ui, -apple-system, Segoe UI\", \"fontSize\": 14, \"primaryColor\": \"#F8FAFC\", \"primaryTextColor\": \"#0F172A\", \"primaryBorderColor\": \"#94A3B8\", \"lineColor\": \"#64748B\", \"secondaryColor\": \"#E2E8F0\", \"tertiaryColor\": \"#FFFFFF\", \"edgeLabelBackground\": \"#FFFFFF\", \"clusterBkg\": \"#F1F5F9\", \"clusterBorder\": \"#CBD5E1\", \"background\": \"#FFFFFF\", \"actorBkg\": \"#F8FAFC\", \"actorBorder\": \"#94A3B8\", \"actorLine\": \"#64748B\", \"noteBkg\": \"#FFF7ED\", \"noteBorderColor\": \"#FDBA74\", \"activationBkgColor\": \"#E2E8F0\", \"activationBorderColor\": \"#94A3B8\"}, \"flowchart\": {\"nodeSpacing\": 40, \"rankSpacing\": 80}}"}
    {"base":"modern","changes":{"layout.node_spacing":"40","layout.rank_spacing":"55","theme.cluster_background":"#F7FAFF","theme.cluster_border":"#D7E0F0","theme.font_family":"Inter, Segoe UI, system-ui, -apple-system, sans-serif","theme.font_size":"16","theme.git_tag_label_border":"#C7D2E5","theme.line_color":"#7A8AA6","theme.pie_colors.0":"#ECECFF","theme.pie_colors.1":"#FFFFDE","theme.pie_colors.10":"hsl(180.0000000000, 99.9999237061%, 76.2745056152%)","theme.pie_colors.11":"hsl(0.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.2":"#ECECFF","theme.pie_colors.3":"hsl(240.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.4":"hsl(60.0000000000, 100.0000000000%, 83.5294189453%)","theme.pie_colors.5":"hsl(240.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.6":"hsl(300.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.7":"hsl(180.0000000000, 99.9999237061%, 86.2745056152%)","theme.pie_colors.8":"hsl(0.0000000000, 99.9999237061%, 96.2745056152%)","theme.pie_colors.9":"hsl(300.0000000000, 99.9999237061%, 76.2745056152%)","theme.pie_legend_text_color":"#333","theme.pie_opacity":"0.7","theme.pie_outer_stroke_color":"#000000","theme.pie_outer_stroke_width":"2","theme.pie_section_text_color":"#333","theme.pie_stroke_color":"#000000","theme.pie_stroke_width":"2","theme.pie_title_text_color":"#333","theme.primary_border_color":"#C7D2E5","theme.primary_color":"#F8FAFF","theme.primary_text_color":"#1C2430","theme.secondary_color":"#EEF2F8","theme.sequence_activation_border":"#666666","theme.sequence_activation_fill":"#F4F4F4","theme.sequence_actor_border":"#666666","theme.sequence_actor_fill":"#EAEAEA","theme.sequence_actor_line":"#999999","theme.sequence_note_border":"#AAAA33","theme.sequence_note_fill":"#FFF5AD","theme.text_color":"#333"},"directive":"{\"theme\": \"base\", \"themeVariables\": {\"fontFamily\": \"Inter, Segoe UI, system-ui, -apple-system, sans-serif\", \"fontSize\": \"13px\", \"primaryColor\": \"#F8FAFF\", \"primaryTextColor\": \"#1C2430\", \"primaryBorderColor\": \"#C7D2E5\", \"lineColor\": \"#7A8AA6\", \"secondaryColor\": \"#EEF2F8\", \"tertiaryColor\": \"#FFFFFF\", \"edgeLabelBackground\": \"#FFFFFF\", \"clusterBkg\": \"#F7FAFF\", \"clusterBorder\": \"#D7E0F0\"}, \"flowchart\": {\"curve\": \"basis\", \"nodeSpacing\": 40, \"rankSpacing\": 55}}"}
    {"base":"mermaid","changes":{"theme.primary_color":"#010101"},"directive":"{\"themeVariables\": {\"primaryColor\": \"#010101\"}}"}
    {"base":"mermaid","changes":{"theme.primary_text_color":"#020202"},"directive":"{\"themeVariables\": {\"primaryTextColor\": \"#020202\"}}"}
    {"base":"mermaid","changes":{"theme.git_tag_label_border":"#030303","theme.primary_border_color":"#030303"},"directive":"{\"themeVariables\": {\"primaryBorderColor\": \"#030303\"}}"}
    {"base":"mermaid","changes":{"theme.line_color":"#040404"},"directive":"{\"themeVariables\": {\"lineColor\": \"#040404\"}}"}
    {"base":"mermaid","changes":{"theme.secondary_color":"#050505"},"directive":"{\"themeVariables\": {\"secondaryColor\": \"#050505\"}}"}
    {"base":"mermaid","changes":{"theme.tertiary_color":"#060606"},"directive":"{\"themeVariables\": {\"tertiaryColor\": \"#060606\"}}"}
    {"base":"mermaid","changes":{"theme.edge_label_background":"#070707"},"directive":"{\"themeVariables\": {\"edgeLabelBackground\": \"#070707\"}}"}
    {"base":"mermaid","changes":{"theme.cluster_background":"#080808"},"directive":"{\"themeVariables\": {\"clusterBkg\": \"#080808\"}}"}
    {"base":"mermaid","changes":{"theme.cluster_border":"#090909"},"directive":"{\"themeVariables\": {\"clusterBorder\": \"#090909\"}}"}
    {"base":"mermaid","changes":{"render.background":"#0a0a0a","theme.background":"#0a0a0a"},"directive":"{\"themeVariables\": {\"background\": \"#0a0a0a\"}}"}
    {"base":"mermaid","changes":{"theme.sequence_actor_fill":"#0b0b0b"},"directive":"{\"themeVariables\": {\"actorBkg\": \"#0b0b0b\"}}"}
    {"base":"mermaid","changes":{"theme.sequence_actor_border":"#0c0c0c"},"directive":"{\"themeVariables\": {\"actorBorder\": \"#0c0c0c\"}}"}
    {"base":"mermaid","changes":{"theme.sequence_actor_line":"#0d0d0d"},"directive":"{\"themeVariables\": {\"actorLine\": \"#0d0d0d\"}}"}
    {"base":"mermaid","changes":{"theme.sequence_note_fill":"#0e0e0e"},"directive":"{\"themeVariables\": {\"noteBkg\": \"#0e0e0e\"}}"}
    {"base":"mermaid","changes":{"theme.sequence_note_border":"#0f0f0f"},"directive":"{\"themeVariables\": {\"noteBorderColor\": \"#0f0f0f\"}}"}
    {"base":"mermaid","changes":{"theme.sequence_activation_fill":"#101010"},"directive":"{\"themeVariables\": {\"activationBkgColor\": \"#101010\"}}"}
    {"base":"mermaid","changes":{"theme.sequence_activation_border":"#111111"},"directive":"{\"themeVariables\": {\"activationBorderColor\": \"#111111\"}}"}
    {"base":"mermaid","changes":{"theme.font_family":"Menlo, monospace"},"directive":"{\"themeVariables\": {\"fontFamily\": \"Menlo, monospace\"}}"}
    {"base":"mermaid","changes":{"theme.font_size":"21.7"},"directive":"{\"themeVariables\": {\"fontSize\": 21.7}}"}
    {"base":"modern","changes":{"render.background":"rgba(1, 2, 3, 0.4)","theme.background":"rgba(1, 2, 3, 0.4)","theme.font_family":"\u30d2\u30e9\u30ae\u30ce\u89d2\u30b4, \u82f9\u65b9","theme.line_color":"","theme.primary_color":"hsl(120deg 100% 50% / 0.5)"},"directive":"{\"themeVariables\": {\"primaryColor\": \"hsl(120deg 100% 50% / 0.5)\", \"lineColor\": \"\", \"fontFamily\": \"\u30d2\u30e9\u30ae\u30ce\u89d2\u30b4, \u82f9\u65b9\", \"background\": \"rgba(1, 2, 3, 0.4)\"}}"}
    {"base":"modern","changes":{},"directive":"{\"themeVariables\": {\"primaryColor\": 1, \"primaryTextColor\": null, \"primaryBorderColor\": 7, \"lineColor\": true, \"secondaryColor\": [\"#111111\"], \"tertiaryColor\": {\"a\": \"#111111\"}, \"fontFamily\": 3, \"fontSize\": \"18\", \"background\": false}}"}
    {"base":"modern","changes":{},"directive":"{\"themeVariables\": {\"fontSize\": null}}"}
    {"base":"modern","changes":{},"directive":"{\"themeVariables\": {\"fontSize\": true}}"}
    {"base":"modern","changes":{},"directive":"{\"themeVariables\": {\"fontSize\": [12]}}"}
    {"base":"modern","changes":{},"directive":"{\"themeVariables\": \"dark\"}"}
    {"base":"modern","changes":{},"directive":"{\"themeVariables\": [{\"primaryColor\": \"#111111\"}]}"}
    {"base":"modern","changes":{},"directive":"{\"flowchart\": 4, \"mindmap\": 5, \"preferredAspectRatio\": null}"}
    {"base":"modern","changes":{},"directive":"{\"flowchart\": [], \"mindmap\": [\"layoutAlgorithm\"], \"preferredAspectRatio\": true}"}
    {"base":"modern","changes":{},"directive":"{\"flowchart\": {\"nodeSpacing\": \"40\", \"rankSpacing\": null, \"orderPasses\": \"3\", \"portPadRatio\": true, \"portPadMin\": [], \"portPadMax\": {}, \"portSideBias\": \"1\"}}"}
    {"base":"modern","changes":{},"directive":"{\"mindmap\": {\"layoutAlgorithm\": 5}}"}
    {"base":"modern","changes":{},"directive":"{\"mindmap\": {\"layoutAlgorithm\": null}}"}
    {"base":"modern","changes":{},"directive":"null"}
    {"base":"modern","changes":{},"directive":"true"}
    {"base":"modern","changes":{},"directive":"3"}
    {"base":"modern","changes":{},"directive":"\"theme\""}
    {"base":"modern","changes":{},"directive":"[]"}
    {"base":"modern","changes":{},"directive":"{}"}
    {"base":"modern","changes":{},"directive":"{\"logLevel\": \"debug\", \"flowchart\": {\"curve\": \"basis\", \"htmlLabels\": false}, \"themeVariables\": {\"noSuch\": \"#fff\"}, \"mindmap\": {\"noSuch\": 1}, \"Theme\": \"base\"}"}
    {"base":"mermaid","changes":{"theme.font_size":"0"},"directive":"{\"themeVariables\": {\"fontSize\": 0}}"}
    {"base":"mermaid","changes":{"theme.font_size":"-12"},"directive":"{\"themeVariables\": {\"fontSize\": -12}}"}
    {"base":"mermaid","changes":{"theme.font_size":"inf"},"directive":"{\"themeVariables\": {\"fontSize\": 1e300}}"}
    {"base":"mermaid","changes":{"theme.font_size":"-inf"},"directive":"{\"themeVariables\": {\"fontSize\": -1e300}}"}
    {"base":"mermaid","changes":{"theme.font_size":"0"},"directive":"{\"themeVariables\": {\"fontSize\": 1e-300}}"}
    {"base":"mermaid","changes":{"theme.font_size":"16777216"},"directive":"{\"themeVariables\": {\"fontSize\": 16777217}}"}
    {"base":"mermaid","changes":{"theme.font_size":"0.1"},"directive":"{\"themeVariables\": {\"fontSize\": 0.1}}"}
    {"base":"mermaid","changes":{"layout.node_spacing":"40.25","layout.rank_spacing":"-3"},"directive":"{\"flowchart\": {\"nodeSpacing\": 40.25, \"rankSpacing\": -3}}"}
    {"base":"mermaid","changes":{"layout.node_spacing":"inf","layout.rank_spacing":"-inf"},"directive":"{\"flowchart\": {\"nodeSpacing\": 1e39, \"rankSpacing\": -1e39}}"}
    {"base":"mermaid","changes":{"layout.node_spacing":"0","layout.rank_spacing":"inf"},"directive":"{\"flowchart\": {\"nodeSpacing\": 0, \"rankSpacing\": 3.4028235677973366e38}}"}
    {"base":"mermaid","changes":{"layout.flowchart.port_pad_max":"inf","layout.flowchart.port_pad_min":"90","layout.flowchart.port_pad_ratio":"-0.5","layout.flowchart.port_side_bias":"-inf"},"directive":"{\"flowchart\": {\"portPadRatio\": -0.5, \"portPadMin\": 90, \"portPadMax\": 1e39, \"portSideBias\": -1e39}}"}
    {"base":"mermaid","changes":{"layout.flowchart.port_pad_max":"-2","layout.flowchart.port_pad_min":"-inf","layout.flowchart.port_pad_ratio":"7.5","layout.flowchart.port_side_bias":"2.5"},"directive":"{\"flowchart\": {\"portPadRatio\": 7.5, \"portPadMin\": -1e39, \"portPadMax\": -2, \"portSideBias\": 2.5}}"}
    {"base":"mermaid","changes":{"layout.flowchart.port_pad_ratio":"inf"},"directive":"{\"flowchart\": {\"portPadRatio\": 1e39}}"}
    {"base":"mermaid","changes":{"layout.flowchart.order_passes":"0"},"directive":"{\"flowchart\": {\"orderPasses\": 0}}"}
    {"base":"mermaid","changes":{"layout.flowchart.order_passes":"7"},"directive":"{\"flowchart\": {\"orderPasses\": 7}}"}
    {"base":"mermaid","changes":{},"directive":"{\"flowchart\": {\"orderPasses\": -1}}"}
    {"base":"mermaid","changes":{},"directive":"{\"flowchart\": {\"orderPasses\": 2.5}}"}
    {"base":"mermaid","changes":{"layout.flowchart.order_passes":"4294967296"},"directive":"{\"flowchart\": {\"orderPasses\": 4294967296}}"}
    {"base":"mermaid","changes":{},"directive":"{\"flowchart\": {\"orderPasses\": 1e30}}"}
    {"base":"mermaid","changes":{},"directive":"{\"flowchart\": {\"orderPasses\": 36893488147419103232}}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"1.5"},"directive":"{\"preferredAspectRatio\": 1.5}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"2"},"directive":"{\"preferredAspectRatio\": 2}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": 0}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": -1.5}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": 1e39}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": 1e-60}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"1.3333334"},"directive":"{\"preferredAspectRatio\": \"4/3\"}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"1.7777778"},"directive":"{\"preferredAspectRatio\": \" 16 : 9 \"}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"1.5"},"directive":"{\"preferredAspectRatio\": \"1.5\"}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"5"},"directive":"{\"preferredAspectRatio\": \"+.5e1\"}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"1.25"},"directive":"{\"preferredAspectRatio\": \"\\u00a01.25\\u3000\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"  \"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"wide\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"16:\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \":9\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"16:0\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"-16:-9\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"16:9:4\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"16/9/4\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"16/9:4\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"inf\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"nan\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"inf:1\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"0x10\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"0x10:9\"}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": \"1e39\"}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"inf"},"directive":"{\"preferredAspectRatio\": \"1e38:1e-38\"}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"0"},"directive":"{\"preferredAspectRatio\": \"1e-38:1e38\"}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"1.7777778"},"directive":"{\"preferredAspectRatio\": {\"width\": 16, \"height\": 9}}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": {\"width\": 16}}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": {\"width\": \"16\", \"height\": \"9\"}}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": {\"width\": 0, \"height\": 9}}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": {\"width\": 1e39, \"height\": 9}}"}
    {"base":"mermaid","changes":{"layout.preferred_aspect_ratio":"inf"},"directive":"{\"preferredAspectRatio\": {\"width\": 1e38, \"height\": 1e-38}}"}
    {"base":"mermaid","changes":{},"directive":"{\"preferredAspectRatio\": [16, 9]}"}
    """#
}
