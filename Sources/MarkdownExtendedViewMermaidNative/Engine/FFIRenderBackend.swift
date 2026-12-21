// FFIRenderBackend.swift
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

#if canImport(Cmmdr)

import Cmmdr
import CoreGraphics
import Foundation

/// Renders with the prebuilt Rust renderer, through its C interface (`Cmmdr`).
///
/// The only file that imports `Cmmdr`. It is compiled out when the binary is not
/// part of the build, which lets the rest of the target build without it.
struct FFIRenderBackend: MermaidRenderBackend {

    /// The renderer version string embedded in the binary.
    var version: String {
        String(cString: mmdr_version())
    }

    /// Load the embedded font ahead of the first render. Idempotent and
    /// thread-safe; rendering is correct without it.
    func warmUp() {
        mmdr_init()
    }

    func render(
        code: String,
        format: MermaidDisplayFormat,
        options: MermaidRenderOptions
    ) -> MermaidRenderResult {
        let bytes = Array(code.utf8)
        var cOptions = Self.mmdrOptions(from: options)
        let raw: UnsafeMutablePointer<MmdrResult>? = bytes.withUnsafeBufferPointer { buffer in
            switch format {
            case .vectorSVG:
                return mmdr_render_svg(buffer.baseAddress, buffer.count, &cOptions)
            case .rasterPNG:
                return mmdr_render_png(buffer.baseAddress, buffer.count, &cOptions)
            }
        }

        // Null only on allocation failure.
        guard let result = raw else {
            return .renderError(message: "renderer returned a null result")
        }
        // The handle is freed exactly once, via the only correct deallocator.
        defer { mmdr_result_free(result) }

        let value = result.pointee

        // ABI guards: the header and the linked binary must agree.
        guard value.abi_version == UInt32(MMDR_ABI_VERSION),
              value.struct_size == UInt32(MemoryLayout<MmdrResult>.size)
        else {
            return .renderError(message: "ABI mismatch between header and binary")
        }

        return Self.mapResult(value, format: format)
    }

    /// The C form of `options`, with the fields that let the binary check that
    /// caller and library agree on the layout of the structure.
    static func mmdrOptions(from options: MermaidRenderOptions) -> MmdrOptions {
        var cOptions = MmdrOptions()
        cOptions.abi_version = UInt32(MMDR_ABI_VERSION)
        cOptions.struct_size = UInt32(MemoryLayout<MmdrOptions>.size)
        cOptions.base_theme = options.baseTheme.rawValue
        cOptions.color_override_mask = options.colorOverrideMask.rawValue
        cOptions.background_rgba = options.backgroundRGBA
        cOptions.foreground_rgba = options.foregroundRGBA
        cOptions.accent_rgba = options.accentRGBA
        cOptions.node_spacing = options.nodeSpacing
        cOptions.rank_spacing = options.rankSpacing
        cOptions.preferred_aspect_w = options.preferredAspectWidth
        cOptions.preferred_aspect_h = options.preferredAspectHeight
        cOptions.max_source_bytes = options.maxSourceBytes
        cOptions.max_nodes = options.maxNodes
        cOptions.timeout_ms = options.timeoutMilliseconds
        return cOptions
    }

    /// Map a validated `MmdrResult` to the Swift result enum. The status→case
    /// mapping is identical for both render functions.
    private static func mapResult(
        _ value: MmdrResult,
        format: MermaidDisplayFormat
    ) -> MermaidRenderResult {
        // `MmdrResult.status` is `int32_t`; the `MmdrStatus` enum imports with a
        // `UInt32` raw value — convert each constant to `Int32` to match.
        switch value.status {
        case Int32(MmdrStatus_Ok.rawValue):
            let payload = decodePayload(value, format: format)
            return .success(payload: payload, intrinsicSize: intrinsicSize(of: payload))

        case Int32(MmdrStatus_ErrUnsupported.rawValue):
            // Payload is the redacted "diagram type not yet supported" message;
            // the concrete type name is not exposed by the C interface.
            return .unsupported(type: nil)

        case Int32(MmdrStatus_ErrUnexpectedToken.rawValue),
             Int32(MmdrStatus_ErrUnknownParticipant.rawValue),
             Int32(MmdrStatus_ErrUnclosedSubgraph.rawValue),
             Int32(MmdrStatus_ErrInvalidDirective.rawValue):
            let locValid = value.loc_valid != 0
            return .parseError(
                message: decodeMessage(value),
                line: locValid ? Int(value.err_line) : nil,
                col: (locValid && value.err_col != 0) ? Int(value.err_col) : nil
            )

        default:
            // 6/7 (defensive UTF-8/null guards), 8 (version), 9 (too large),
            // 99 (panic, redacted), and any unexpected code map to a generic,
            // safe render error. Status 10 (ErrTimeout) is never emitted.
            return .renderError(message: decodeMessage(value))
        }
    }

    /// Intrinsic size of a successful payload. SVG → its `viewBox`/`width`-
    /// `height`; PNG carries no viewBox, so `.zero` (the view sizes a PNG
    /// from the image's own pixel aspect).
    private static func intrinsicSize(of payload: MermaidRenderPayload) -> CGSize {
        switch payload {
        case let .svg(svg):
            guard let size = SVGSizing.intrinsicSize(fromSVG: svg) else { return .zero }
            return CGSize(width: size.width, height: size.height)
        case .png:
            return .zero
        }
    }

    /// Decode a successful payload per format: SVG → UTF-8 `String`, PNG → raw
    /// `Data`. Empty payload yields an empty value of the matching kind.
    private static func decodePayload(
        _ value: MmdrResult,
        format: MermaidDisplayFormat
    ) -> MermaidRenderPayload {
        switch format {
        case .vectorSVG:
            return .svg(decodeMessage(value))
        case .rasterPNG:
            guard let ptr = value.data_ptr, let count = payloadCount(value) else {
                return .png(Data())
            }
            return .png(Data(bytes: ptr, count: count))
        }
    }

    /// Decode the payload bytes as a UTF-8 string (SVG text or a redacted
    /// error message). Returns "" on a null/empty/oversized/invalid payload.
    private static func decodeMessage(_ value: MmdrResult) -> String {
        guard let ptr = value.data_ptr, let count = payloadCount(value) else { return "" }
        let buffer = UnsafeBufferPointer(start: ptr, count: count)
        return String(decoding: buffer, as: UTF8.self)
    }

    /// Validate `data_len` (a `u64` from the binary) and narrow it to `Int`.
    /// Returns nil for an empty payload or one larger than `Int.max` — a
    /// `UInt64 → Int` conversion that overflowed would trap, so it is rejected
    /// defensively rather than trusted.
    private static func payloadCount(_ value: MmdrResult) -> Int? {
        let len = value.data_len
        guard len > 0, len <= UInt64(Int.max) else { return nil }
        return Int(len)
    }
}

#endif
