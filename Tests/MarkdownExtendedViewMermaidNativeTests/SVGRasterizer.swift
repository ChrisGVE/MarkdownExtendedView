// SVGRasterizer.swift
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

import CoreGraphics
import Foundation
import ImageIO
import MarkdownExtendedView
import SVGView
import SwiftUI
import UniformTypeIdentifiers
@testable import MarkdownExtendedViewMermaidNative

/// Draws SVG documents into PNG images as the app shows them, without a window.
///
/// A document takes the way through `MermaidNativeView`: it is sanitised, read by
/// SVGView, fitted to the available area and laid on the background of the theme.
enum SVGRasterizer {
    /// A document with the size in pixels and the appearance to draw it in.
    struct Request: Sendable {
        let svg: String
        let width: Int
        let height: Int
        var colorScheme: ColorScheme = .light
    }

    enum Failure: Error, Equatable {
        /// SVGView found no document in the text.
        case unreadableDocument
        case noImage
    }

    /// Draw each request and return the images in the same order.
    ///
    /// Reading a document and encoding an image run in parallel. SwiftUI draws on
    /// the main actor only, so the drawing itself is one image after the other.
    static func pngs(of requests: [Request]) async throws -> [Data] {
        warmUp
        return try await withThrowingTaskGroup(of: (Int, Data).self) { group in
            for (index, request) in requests.enumerated() {
                group.addTask {
                    let document = try Document(request)
                    let image = try await draw(document, as: request)
                    return (index, try encode(image))
                }
            }
            var images = [Data](repeating: Data(), count: requests.count)
            for try await (index, image) in group { images[index] = image }
            return images
        }
    }

    static func png(of request: Request) async throws -> Data {
        try await pngs(of: [request])[0]
    }

    /// A document read by SVGView. It is handed on once and never changed.
    private struct Document: @unchecked Sendable {
        let node: SVGNode
        let aspectRatio: CGFloat?

        init(_ request: Request) throws {
            let svg = SVGSanitizer.sanitize(request.svg)
            guard let node = SVGParser.parse(string: svg) else { throw Failure.unreadableDocument }
            self.node = node
            aspectRatio = SVGSizing.intrinsicSize(fromSVG: svg)?.aspectRatio
        }
    }

    /// SVGView creates shared regular expressions on first use, without a lock.
    /// Using all of them once here makes reading in parallel safe.
    private static let warmUp: Void = {
        _ = SVGParser.parse(string: """
            <svg xmlns="http://www.w3.org/2000/svg" width="1px" height="1px"><mask id="m"/>\
            <g transform="translate(1 1)" mask="url(#m)"><text font-size="1px">a</text></g></svg>
            """)
    }()

    @MainActor
    private static func draw(_ document: Document, as request: Request) throws -> CGImage {
        let size = CGSize(width: request.width, height: request.height)
        let view = SVGView(svg: document.node)
            .aspectRatio(document.aspectRatio, contentMode: .fit)
            .frame(width: size.width, height: size.height)
            .background(MarkdownTheme().codeBackgroundColor)
            .environment(\.colorScheme, request.colorScheme)
            .environment(\.locale, Locale(identifier: "en_US_POSIX"))

        // A context of our own has the same pixel format and colour space on every
        // machine, whatever display is attached.
        guard
            let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil, width: request.width, height: request.height,
                bitsPerComponent: 8, bytesPerRow: request.width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        else { throw Failure.noImage }
        let renderer = ImageRenderer(content: view)
        renderer.proposedSize = ProposedViewSize(size)
        renderer.render(rasterizationScale: 1) { _, draw in draw(context) }
        guard let image = context.makeImage() else { throw Failure.noImage }
        return image
    }

    static func encode(_ image: CGImage) throws -> Data {
        let data = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
        else { throw Failure.noImage }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw Failure.noImage }
        return data as Data
    }
}
