// RenderOptionsGolden.swift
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

/// Render options turned into a theme and layout settings by the Rust wrapper.
enum RenderOptionsGolden {
    /// Each line is a JSON object: the base palette, the colour mask, the three
    /// colours (background, foreground, accent), the four sizes (node spacing,
    /// rank spacing, aspect width, aspect height), and every setting that differs
    /// afterwards from the base palette and the default layout.
    static let cases = #"""
    {"base":0,"changes":{},"colors":[0,0,0],"mask":0,"sizes":["0","0","0","0"]}
    {"base":1,"changes":{},"colors":[0,0,0],"mask":0,"sizes":["0","0","0","0"]}
    {"base":0,"changes":{},"colors":[2864434397,287454020,1432778632],"mask":0,"sizes":["0","0","0","0"]}
    {"base":0,"changes":{"theme.background":"#010203FF"},"colors":[16909311,4294967295,4294967295],"mask":1,"sizes":["0","0","0","0"]}
    {"base":1,"changes":{"theme.background":"#00000000"},"colors":[0,0,0],"mask":1,"sizes":["0","0","0","0"]}
    {"base":0,"changes":{"theme.line_color":"#0A0B0C0D","theme.text_color":"#0A0B0C0D"},"colors":[0,168496141,0],"mask":2,"sizes":["0","0","0","0"]}
    {"base":0,"changes":{"theme.primary_color":"#99887766"},"colors":[0,0,2575857510],"mask":4,"sizes":["0","0","0","0"]}
    {"base":1,"changes":{"theme.background":"#11111111","theme.line_color":"#22222222","theme.primary_color":"#ABCDEF01","theme.text_color":"#22222222"},"colors":[286331153,572662306,2882400001],"mask":7,"sizes":["0","0","0","0"]}
    {"base":0,"changes":{"theme.background":"#010101FF","theme.line_color":"#020202FF","theme.primary_color":"#030303FF","theme.text_color":"#020202FF"},"colors":[16843263,33686271,50529279],"mask":4294967295,"sizes":["0","0","0","0"]}
    {"base":0,"changes":{},"colors":[16843263,33686271,50529279],"mask":4294967288,"sizes":["0","0","0","0"]}
    {"base":0,"changes":{"layout.node_spacing":"40","layout.rank_spacing":"80.5"},"colors":[0,0,0],"mask":0,"sizes":["40","80.5","0","0"]}
    {"base":0,"changes":{"layout.preferred_aspect_ratio":"1.7777778"},"colors":[0,0,0],"mask":0,"sizes":["-1","-0.5","16","9"]}
    {"base":0,"changes":{},"colors":[0,0,0],"mask":0,"sizes":["NaN","NaN","NaN","NaN"]}
    {"base":0,"changes":{"layout.node_spacing":"inf","layout.rank_spacing":"inf"},"colors":[0,0,0],"mask":0,"sizes":["inf","inf","inf","inf"]}
    {"base":0,"changes":{"layout.node_spacing":"0.000000000000000000000000000000000000000000001","layout.rank_spacing":"300000000000000000000000000000000000000"},"colors":[0,0,0],"mask":0,"sizes":["0.000000000000000000000000000000000000000000001","300000000000000000000000000000000000000","16","0"]}
    {"base":0,"changes":{},"colors":[0,0,0],"mask":0,"sizes":["0","0","0","9"]}
    {"base":0,"changes":{},"colors":[0,0,0],"mask":0,"sizes":["0","0","-16","-9"]}
    {"base":0,"changes":{"layout.preferred_aspect_ratio":"1.3333334"},"colors":[0,0,0],"mask":0,"sizes":["0","0","4","3"]}
    {"base":0,"changes":{"layout.preferred_aspect_ratio":"inf"},"colors":[0,0,0],"mask":0,"sizes":["0","0","300000000000000000000000000000000000000","0.00000000000000000000000000000000000001"]}
    {"base":0,"changes":{"layout.preferred_aspect_ratio":"0"},"colors":[0,0,0],"mask":0,"sizes":["0","0","0.00000000000000000000000000000000000001","300000000000000000000000000000000000000"]}
    """#
}
