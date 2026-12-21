// TimelineModel.swift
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

/// A point in time and what happened then.
struct TimelineEvent: Equatable, Sendable {
    var time: String
    var events: [String]
    var section: String?
}

/// The content of a timeline.
struct TimelineData: Equatable, Sendable {
    var title: String?
    var events: [TimelineEvent] = []
    /// Section names in source order.
    var sections: [String] = []
    var direction: Direction?
}
