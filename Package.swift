// swift-tools-version: 5.9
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

// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import Foundation

// The optional product `MarkdownExtendedViewMermaidNative` renders Mermaid
// diagrams without a web view. The environment variable `MEV_MERMAID_NATIVE`
// decides whether the manifest declares it, and with which renderer:
//
//   unset             core product only
//   swift             native product with the Swift engine alone; no binary needed
//   any other value   native product with the Swift engine and the prebuilt Rust
//                     renderer (the scripts use `1`)
//
// The prebuilt renderer is a local `binaryTarget` at
// `Artifacts/MermaidFFI.xcframework`. That file is a gitignored build product,
// made on demand by scripts/build-xcframework.sh. SwiftPM validates every declared
// binary target when it plans a build, so declaring this one unconditionally would
// break every build of a fresh clone, the core product included.
//
//   MEV_MERMAID_NATIVE=swift swift test      # Swift engine, no binary
//
//   ./scripts/build-xcframework.sh           # build the binary once
//   MEV_MERMAID_NATIVE=1 swift test          # both renderers
//
// Use a separate `--scratch-path` for each configuration. Sources test for the
// binary with `#if canImport(Cmmdr)`, and a `Cmmdr` module left in a shared build
// folder would make that test succeed without the binary.
let nativeMode = ProcessInfo.processInfo.environment["MEV_MERMAID_NATIVE"]
let buildNative = nativeMode != nil
let includePrebuiltRenderer = buildNative && nativeMode != "swift"

var products: [Product] = [
    .library(
        name: "MarkdownExtendedView",
        targets: ["MarkdownExtendedView"]
    ),
]

var dependencies: [Package.Dependency] = [
    // Apple's official Markdown parser (CommonMark + GFM extensions)
    .package(url: "https://github.com/apple/swift-markdown.git", from: "0.4.0"),
    // Companion library for native LaTeX rendering in SwiftUI with extended symbol coverage
    .package(url: "https://github.com/ChrisGVE/ExtendedSwiftMath.git", from: "2.0.1"),
]

var targets: [Target] = [
    .target(
        name: "MarkdownExtendedView",
        dependencies: [
            .product(name: "Markdown", package: "swift-markdown"),
            .product(name: "ExtendedSwiftMath", package: "ExtendedSwiftMath"),
        ]
    ),
    .testTarget(
        name: "MarkdownExtendedViewTests",
        dependencies: ["MarkdownExtendedView"]
    ),
]

if buildNative {
    // The core product above stays free of the binary and of SVGView. The name of
    // this product is provisional.
    products.append(
        .library(
            name: "MarkdownExtendedViewMermaidNative",
            targets: ["MarkdownExtendedViewMermaidNative"]
        )
    )

    // Displays the rendered SVG. SVGView 1.0.6 requires iOS 14 and macOS 11, below
    // the platform floor of this package.
    dependencies.append(
        .package(url: "https://github.com/exyte/SVGView.git", from: "1.0.6")
    )

    var nativeDependencies: [Target.Dependency] = [
        "MarkdownExtendedView",
        .product(name: "SVGView", package: "SVGView"),
    ]

    if includePrebuiltRenderer {
        // The module imported in Swift is `Cmmdr`, named by the module map inside
        // the xcframework.
        targets.append(
            .binaryTarget(
                name: "CMermaidFFI",
                path: "Artifacts/MermaidFFI.xcframework"
            )
        )
        nativeDependencies.insert("CMermaidFFI", at: 0)
    }

    targets += [
        // The only target that depends on SVGView and on the prebuilt renderer,
        // which keeps both out of the core target.
        .target(
            name: "MarkdownExtendedViewMermaidNative",
            dependencies: nativeDependencies,
            // The font is compiled in as a constant that
            // scripts/generate-embedded-font.sh makes from this folder.
            exclude: ["Engine/Fonts"]
        ),
        .testTarget(
            name: "MarkdownExtendedViewMermaidNativeTests",
            dependencies: ["MarkdownExtendedViewMermaidNative"],
            // Snapshot references are read by path via #filePath, not bundled;
            // exclude them so SPM does not warn about unhandled files.
            exclude: ["Fixtures"]
        ),
    ]
}

let package = Package(
    name: "MarkdownExtendedView",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: products,
    dependencies: dependencies,
    targets: targets
)
