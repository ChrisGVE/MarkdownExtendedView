// SwiftRenderBackend.swift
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

/// Renders with the engine written in Swift. Needs no prebuilt binary.
///
/// Diagram kinds are added one at a time. A kind the engine does not draw yet is
/// reported as `.unsupported`, and the view then shows the source. No kind is
/// drawn so far.
struct SwiftRenderBackend: MermaidRenderBackend {

    /// Names the Rust renderer, and its version, that the engine reproduces.
    let version = "swift (mermaid-rs-renderer 0.2.2)"

    /// Loads the font and the width tables that measuring text needs.
    ///
    /// An unusable font is not reported here. `TextMeasurer` remembers the failure,
    /// and its `prepare()` throws again when a render asks.
    func warmUp() {
        try? TextMeasurer.shared.prepare()
        _ = LayoutText.charWidthFactor(of: " ")
    }

    func render(
        code: String,
        format: MermaidDisplayFormat,
        options: MermaidRenderOptions
    ) -> MermaidRenderResult {
        MermaidError.unsupported(nil).renderResult
    }
}
