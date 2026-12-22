// EdgeLabelPadding.swift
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

/// Space kept free around the text of an edge label, on each side.
struct EdgeLabelPadding: Equatable, Sendable {
    var x: Float
    var y: Float

    /// Padding of a label in the middle of an edge.
    static func center(for kind: DiagramKind) -> EdgeLabelPadding {
        switch kind {
        case .state: return EdgeLabelPadding(x: 3, y: 1.6)
        case .flowchart: return EdgeLabelPadding(x: 4.5, y: 2.2)
        default: return EdgeLabelPadding(x: 4, y: 2)
        }
    }

    /// Padding of a label at one end of an edge, such as a multiplicity.
    static func endpoint(for kind: DiagramKind) -> EdgeLabelPadding {
        switch kind {
        case .state: return EdgeLabelPadding(x: 2.6, y: 1.4)
        case .flowchart: return EdgeLabelPadding(x: 3.4, y: 1.8)
        case .class: return EdgeLabelPadding(x: 3.2, y: 1.6)
        default: return EdgeLabelPadding(x: 3, y: 1.6)
        }
    }
}
