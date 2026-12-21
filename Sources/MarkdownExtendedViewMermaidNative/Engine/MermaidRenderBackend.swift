// MermaidRenderBackend.swift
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

/// An implementation of Mermaid rendering.
///
/// Two exist side by side: `SwiftRenderBackend`, always present, and
/// `FFIRenderBackend`, compiled only when the prebuilt `Cmmdr` module is
/// available. Rendering is synchronous and can be slow; `MermaidRenderGuard`
/// moves it off the calling actor and bounds the wait.
protocol MermaidRenderBackend: Sendable {
    /// Name and version of the implementation. Never empty.
    var version: String { get }

    /// Prepare shared state ahead of the first render. Safe to call repeatedly.
    func warmUp()

    func render(
        code: String,
        format: MermaidDisplayFormat,
        options: MermaidRenderOptions
    ) -> MermaidRenderResult
}

/// Chooses the backend that serves `MermaidNativeRenderer`.
enum MermaidBackendSelector {

    /// Environment variable naming the backend: `swift` or `ffi`.
    static let environmentKey = "MEV_MERMAID_BACKEND"

    /// The backend of this process.
    ///
    /// Chosen once, so that results already in `MermaidRenderCache` always come
    /// from the backend in use.
    static let current = backend(for: ProcessInfo.processInfo.environment)

    /// The backend that `environment` asks for.
    ///
    /// Without the `Cmmdr` module there is only the Swift backend. With it, the
    /// prebuilt renderer serves unless `swift` is asked for.
    static func backend(for environment: [String: String]) -> any MermaidRenderBackend {
        #if canImport(Cmmdr)
        if environment[environmentKey] != "swift" {
            return FFIRenderBackend()
        }
        #endif
        return SwiftRenderBackend()
    }
}
