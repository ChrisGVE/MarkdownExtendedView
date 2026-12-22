// MermaidConfig+Default.swift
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

extension MermaidConfig {
    /// The settings that apply when nothing is configured: the classic Mermaid
    /// palette and the default layout.
    ///
    /// A render through `MermaidRenderOptions` starts from the modern palette
    /// instead; use `MermaidRenderOptions.config` for that.
    init() {
        self.init(theme: .mermaidDefault)
    }
}
