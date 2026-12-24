// ProcessorTime.swift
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

/// Measures work by the time that its thread spends on it, which hardly depends on what
/// else the machine is doing.
enum ProcessorTime {
    /// The seconds that this thread spends on `work`.
    static func seconds(of work: () throws -> Void) rethrows -> Double {
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        try work()
        return Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1e9
    }

    /// The seconds that `work` takes in a task that is cancelled before, as a part of those
    /// that it takes otherwise.
    static func shareWhenCancelled(_ work: @escaping @Sendable () -> Void) async -> Double {
        let whole = await Task { seconds(of: work) }.value
        let cancelled = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return seconds(of: work)
        }.value
        return cancelled / whole
    }
}
