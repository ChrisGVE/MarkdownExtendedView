// CenterLabelSteps.swift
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

extension LabelPlacement {
    /// The places tried for a centre label, relative to an anchor on its edge.
    ///
    /// Of two equally good places the one tried first wins, so the order counts.
    struct CenterLabelSteps {
        /// Steps along and across the edge, in label sizes.
        struct Sweep {
            let tangents: [Float]
            let normals: [Float]
        }

        /// Clear distances to the edge, in user units, tried at `bandTangents`. They do
        /// not depend on the size of the label, so a large label can stay close too.
        let gaps: [Float]
        let bandTangents: [Float]
        let near: Sweep
        /// Tried when no place in `near` is free.
        let wide: Sweep

        static func steps(for kind: DiagramKind) -> CenterLabelSteps {
            switch kind {
            case .flowchart: return flowchart
            case .state: return state
            default: return other
            }
        }

        /// The places on top of the edge come last here.
        private static let flowchart = CenterLabelSteps(
            gaps: [0.8, 1.4, 2.0, 3.0, 4.4, 6.2],
            bandTangents: [0.0, 0.3, -0.3, 0.8, -0.8, 1.4, -1.4],
            near: Sweep(
                tangents: [0.0, 0.3, -0.3, 0.8, -0.8, 1.4, -1.4, 2.2, -2.2, 3.2, -3.2],
                normals: [
                    0.6, -0.6, 1.0, -1.0, 1.4, -1.4, 0.35, -0.35, 2.0, -2.0, 2.8, -2.8, 0.0,
                ]
            ),
            wide: Sweep(
                tangents: [
                    0.0, 0.8, -0.8, 1.6, -1.6, 2.6, -2.6, 3.8, -3.8, 5.2, -5.2, 6.6, -6.6, 8.0,
                    -8.0, 10.0, -10.0,
                ],
                normals: [
                    0.6, -0.6, 1.2, -1.2, 2.0, -2.0, 3.0, -3.0, 4.0, -4.0, 5.2, -5.2, 6.5, -6.5,
                    0.0,
                ]
            )
        )

        private static let state = CenterLabelSteps(
            gaps: [0.8, 1.3, 1.9, 2.8, 3.9, 5.3],
            bandTangents: [0.0, 0.12, -0.12, 0.35, -0.35, 0.8, -0.8],
            near: Sweep(
                tangents: [
                    0.0, 0.12, -0.12, 0.2, -0.2, 0.35, -0.35, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0,
                    3.0, -3.0,
                ],
                normals: [
                    0.0, 0.12, -0.12, 0.22, -0.22, 0.35, -0.35, 0.45, -0.45, 0.5, -0.5, 0.55,
                    -0.55, 0.6, -0.6, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0,
                ]
            ),
            wide: Sweep(
                tangents: [
                    0.0, 0.12, -0.12, 0.35, -0.35, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, 3.2, -3.2,
                    4.2, -4.2, 5.4, -5.4,
                ],
                normals: [
                    0.0, 0.45, -0.45, 0.5, -0.5, 0.55, -0.55, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0,
                    4.0, -4.0, 5.0, -5.0,
                ]
            )
        )

        private static let other = CenterLabelSteps(
            gaps: [0.8, 1.4, 2.1, 3.0, 4.1, 5.6],
            bandTangents: [0.0, 0.2, -0.2, 0.6, -0.6, 1.2, -1.2],
            near: Sweep(
                tangents: [0.0, 0.2, -0.2, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, 3.0, -3.0],
                normals: [
                    0.0, 0.15, -0.15, 0.35, -0.35, 0.6, -0.6, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0,
                ]
            ),
            wide: Sweep(
                tangents: [
                    0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, 3.2, -3.2, 4.2, -4.2, 5.4, -5.4,
                ],
                normals: [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0, 4.0, -4.0, 5.0, -5.0]
            )
        )
    }
}
