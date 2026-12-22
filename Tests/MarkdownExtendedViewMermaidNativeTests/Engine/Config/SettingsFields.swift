// SettingsFields.swift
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

import XCTest

@testable import MarkdownExtendedViewMermaidNative

/// The settings of a value as a flat list of paths, such as
/// `layout.flowchart.orderPasses`, for comparison with serialised Rust settings.
struct SettingsFields: Equatable {
    /// A number keeps its exact value; everything else is compared as text.
    enum Field: Equatable {
        case number(UInt32)
        case other(String)
        case unset
    }

    private(set) var fields: [String: Field] = [:]

    /// Collect the stored properties of `value`, whatever their depth.
    init(of value: Any) {
        collect(value, path: "")
    }

    /// Read one serialised Rust structure.
    init(json: String) throws {
        let object = try JSONSerialization.jsonObject(with: Data(json.utf8))
        collect(object, path: "")
    }

    /// These settings with the changes that Rust reports, given as text by path.
    func applying(_ changes: [String: String]) throws -> SettingsFields {
        var result = self
        for (rustPath, text) in changes {
            let path = Self.camelCase(rustPath)
            switch try XCTUnwrap(fields[path], "no setting named \(path)") {
            // The settings that can be unset and that a directive reaches are numbers.
            case .number, .unset: result.fields[path] = .number(try XCTUnwrap(Float(text)).bitPattern)
            case .other: result.fields[path] = .other(text)
            }
        }
        return result
    }

    /// The paths at which two lists differ, for failure messages.
    func differences(from other: SettingsFields) -> [String] {
        Set(fields.keys).union(other.fields.keys).filter { fields[$0] != other.fields[$0] }.sorted()
    }

    private mutating func collect(_ value: Any, path: String) {
        switch value {
        case let value as Float: fields[path] = .number(value.bitPattern)
        case let value as String: fields[path] = .other(value)
        case let value as NSNumber: fields[path] = .number(value.floatValue.bitPattern)
        case let value as [String: Any]:
            for (key, member) in value { collect(member, path: Self.join(path, Self.camelCase(key))) }
        case let value as [Any]:
            for (index, element) in value.enumerated() { collect(element, path: Self.join(path, String(index))) }
        default: collectProperties(of: value, path: path)
        }
    }

    private mutating func collectProperties(of value: Any, path: String) {
        let mirror = Mirror(reflecting: value)
        if mirror.displayStyle == .optional {
            if let wrapped = mirror.children.first?.value {
                collect(wrapped, path: path)
            } else {
                fields[path] = .unset
            }
        } else if mirror.children.isEmpty {
            fields[path] = .other(String(describing: value))
        } else {
            for child in mirror.children { collect(child.value, path: Self.join(path, child.label ?? "?")) }
        }
    }

    private static func join(_ path: String, _ name: String) -> String {
        path.isEmpty ? name : "\(path).\(name)"
    }

    /// `node_spacing` as `nodeSpacing`, in every part of a path.
    private static func camelCase(_ path: String) -> String {
        path.split(separator: ".").map { part in
            let words = part.split(separator: "_")
            return words.dropFirst().reduce(String(words[0])) { $0 + $1.prefix(1).uppercased() + $1.dropFirst() }
        }.joined(separator: ".")
    }
}
