// MermaidNativeRenderer.swift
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

/// Renders Mermaid source to SVG or PNG, without a web view.
///
/// The work is done by one of two implementations, chosen once per process: the
/// prebuilt Rust renderer when it is part of the build, otherwise the Swift
/// engine. Setting the environment variable `MEV_MERMAID_BACKEND` to `swift`
/// selects the Swift engine even when the prebuilt renderer is present.
///
/// `render` is synchronous. `MermaidRenderGuard` adds caching, a source size limit
/// and a deadline, and is what the view uses.
public enum MermaidNativeRenderer {

    /// Name and version of the renderer in use.
    public static var version: String {
        MermaidBackendSelector.current.version
    }

    /// Prepare the renderer ahead of the first render, to shorten it. Idempotent
    /// and thread-safe; rendering is correct without it.
    public static func warmUp() {
        MermaidBackendSelector.current.warmUp()
    }

    /// Render `code` to the requested `format`, returning a status-mapped
    /// result. When `options` is nil the renderer applies its own defaults (256 KB
    /// source cap, 5000-node cap, modern theme); pass a `ThemeMapper`-built
    /// value to override theme/spacing/caps.
    ///
    /// There is no deadline: the call blocks its thread until the picture is ready, which
    /// can take many seconds for a large diagram. Use `MermaidRenderGuard.render` for
    /// sources that you do not know.
    public static func render(
        code: String,
        format: MermaidDisplayFormat,
        options: MermaidRenderOptions? = nil
    ) -> MermaidRenderResult {
        MermaidBackendSelector.current.render(
            code: code,
            format: format,
            options: options ?? MermaidRenderOptions()
        )
    }
}
