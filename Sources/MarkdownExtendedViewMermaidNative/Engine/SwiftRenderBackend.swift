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

import CoreGraphics

/// Renders with the engine written in Swift. Needs no prebuilt binary.
///
/// It draws flowcharts, class, state, entity-relationship and sequence diagrams, and pie
/// and Gantt charts as SVG. Another kind is reported as `.unsupported`, and the view then shows the source. So is
/// every request for a PNG, which the engine does not make yet.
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

    /// Stops soon after the task is cancelled. The result is a `.renderError` then.
    func render(
        code: String,
        format: MermaidDisplayFormat,
        options: MermaidRenderOptions
    ) -> MermaidRenderResult {
        guard code.utf8.count <= Self.maxSourceBytes(options) else {
            return .renderError(message: "diagram source too large")
        }
        guard format == .vectorSVG else { return MermaidError.unsupported(nil).renderResult }
        return Self.result {
            try MermaidEngine.renderSVG(
                code, config: options.config,
                maxNodes: options.maxNodes == 0 ? nil : Int(options.maxNodes)
            )
        }
    }

    private static func maxSourceBytes(_ options: MermaidRenderOptions) -> Int {
        options.maxSourceBytes == 0
            ? MermaidRenderGuard.maxSourceBytes : Int(options.maxSourceBytes)
    }

    /// The result that stands for the document that `render` returns, or for its error.
    static func result(of render: () throws -> String) -> MermaidRenderResult {
        do {
            let svg = try render()
            let size = SVGSizing.intrinsicSize(fromSVG: svg)
            return .success(
                payload: .svg(svg),
                intrinsicSize: size.map { CGSize(width: $0.width, height: $0.height) } ?? .zero
            )
        } catch let error as MermaidError {
            return error.renderResult
        } catch is CancellationError {
            return .renderError(message: "render cancelled")
        } catch {
            return MermaidError.internalFailure(reason: "\(error)").renderResult
        }
    }
}
