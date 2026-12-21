// GanttModel.swift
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

/// The state of a task, given by a tag in the source.
enum GanttStatus: Equatable, Sendable {
    case done
    case active
    case crit
    case milestone
}

/// A task of a Gantt chart. Dates and durations are the source text, not yet parsed.
struct GanttTask: Equatable, Sendable {
    var id: String
    var label: String
    var start: String?
    var duration: String?
    /// Id of the task this one follows.
    var after: String?
    var section: String?
    var status: GanttStatus?
}
