// SVGMarkers.swift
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

/// The arrowheads a path can carry at its ends.
enum SVGMarkerShape: CaseIterable, Sendable {
    case arrowEnd
    case arrowStart
    case messageEnd
    case messageStart
    /// Either end of a transition in a state diagram.
    case transition
    case openTriangleEnd
    case openTriangleStart
    case dependencyEnd
    case dependencyStart

    fileprivate var name: StaticString {
        switch self {
        case .arrowEnd: return "arrow"
        case .arrowStart: return "arrow-start"
        case .messageEnd: return "arrow-seq"
        case .messageStart: return "arrow-start-seq"
        case .transition: return "arrow-state"
        case .openTriangleEnd: return "arrow-class-open"
        case .openTriangleStart: return "arrow-class-open-start"
        case .dependencyEnd: return "arrow-class-dep"
        case .dependencyStart: return "arrow-class-dep-start"
        }
    }

    /// The attributes that place and size the marker, copied from the Rust
    /// renderer. They were tuned by eye against Mermaid; do not derive them anew.
    fileprivate var frame: StaticString {
        switch self {
        case .arrowEnd:
            return #"viewBox="0 0 10 10" refX="5" refY="5" markerUnits="userSpaceOnUse" markerWidth="8" markerHeight="8" orient="auto""#
        case .arrowStart:
            return #"viewBox="0 0 10 10" refX="4.5" refY="5" markerUnits="userSpaceOnUse" markerWidth="8" markerHeight="8" orient="auto""#
        case .messageEnd:
            return #"viewBox="-1 0 12 10" refX="7.9" refY="5" markerUnits="userSpaceOnUse" markerWidth="12" markerHeight="12" orient="auto-start-reverse""#
        case .messageStart:
            return #"viewBox="-1 0 12 10" refX="2.1" refY="5" markerUnits="userSpaceOnUse" markerWidth="12" markerHeight="12" orient="auto""#
        case .transition:
            return #"viewBox="0 0 20 14" refX="19" refY="7" markerUnits="userSpaceOnUse" markerWidth="20" markerHeight="14" orient="auto""#
        case .openTriangleEnd:
            return #"viewBox="0 0 20 14" refX="1" refY="7" markerUnits="userSpaceOnUse" markerWidth="20" markerHeight="14" orient="auto""#
        case .openTriangleStart:
            return #"viewBox="0 0 20 14" refX="18" refY="7" markerUnits="userSpaceOnUse" markerWidth="20" markerHeight="14" orient="auto""#
        case .dependencyEnd:
            return #"viewBox="0 0 20 14" refX="13" refY="7" markerUnits="userSpaceOnUse" markerWidth="20" markerHeight="14" orient="auto""#
        case .dependencyStart:
            return #"viewBox="0 0 20 14" refX="6" refY="7" markerUnits="userSpaceOnUse" markerWidth="20" markerHeight="14" orient="auto""#
        }
    }

    fileprivate var outline: StaticString {
        switch self {
        case .arrowEnd: return "M 0 0 L 10 5 L 0 10 z"
        case .arrowStart: return "M 0 5 L 10 10 L 10 0 z"
        case .messageEnd: return "M -1 0 L 10 5 L 0 10 z"
        case .messageStart: return "M 11 0 L 0 5 L 11 10 z"
        case .transition: return "M 19 7 L 9 13 L 14 7 L 9 1 Z"
        case .openTriangleEnd, .openTriangleStart: return "M 1 7 L 18 13 V 1 Z"
        case .dependencyEnd: return "M 18 7 L 9 13 L 14 7 L 9 1 Z"
        case .dependencyStart: return "M 5 7 L 9 13 L 1 7 L 9 1 Z"
        }
    }

    fileprivate var isFilled: Bool {
        self != .openTriangleEnd && self != .openTriangleStart
    }
}

/// The arrowhead definitions of one diagram.
///
/// A marker cannot take the colour of the path it ends, so there is one set of
/// markers for each colour that an edge has.
struct SVGMarkers {
    /// The line colour of the theme, then the colours set on edges as they appear.
    private(set) var colors: [String] = []
    private var indexByColor: [String: Int] = [:]
    private let shapes: [SVGMarkerShape]

    init(layout: Layout, theme: Theme) {
        var shapes: [SVGMarkerShape] = [.arrowEnd, .arrowStart]
        if case .sequence = layout.diagram { shapes += [.messageEnd, .messageStart] }
        if layout.kind == .state { shapes.append(.transition) }
        if layout.kind == .class {
            shapes += [.openTriangleEnd, .openTriangleStart, .dependencyEnd, .dependencyStart]
        }
        self.shapes = shapes

        for color in [theme.lineColor] + layout.edges.compactMap(\.overrideStyle.stroke)
        where indexByColor[color] == nil {
            indexByColor[color] = colors.count
            colors.append(color)
        }
    }

    /// The `<defs>` element with every marker.
    var definitions: SVGMarkup {
        var markup: SVGMarkup = "<defs>"
        for (index, color) in colors.enumerated() {
            for shape in shapes {
                let fill: SVGMarkup = shape.isFilled ? "\(attribute: color)" : "none"
                markup.append(
                    """
                    <marker id="\(shape.name)-\(index)" \(shape.frame)>\
                    <path d="\(shape.outline)" fill="\(fill)" stroke="\(attribute: color)" \
                    stroke-width="1" stroke-dasharray="1,0"/></marker>
                    """
                )
            }
        }
        markup.append("</defs>")
        return markup
    }

    /// The value of the `marker-start` or `marker-end` attribute that puts `shape`
    /// at an end of an edge drawn in `color`.
    func reference(to shape: SVGMarkerShape, color: String) -> SVGMarkup {
        "url(#\(shape.name)-\(indexByColor[color] ?? 0))"
    }
}
