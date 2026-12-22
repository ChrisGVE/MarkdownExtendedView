// GraphDump.swift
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

@testable import MarkdownExtendedViewMermaidNative

/// Writes a parsed flowchart as text, one line per element, with every field.
///
/// The program that recorded the results of the Rust renderer writes the same
/// format. Numbers appear as their bit patterns and other than printable ASCII
/// scalars as escapes, so two dumps are equal only if the graphs are.
enum GraphDump {
    static func lines(_ diagram: ParsedDiagram) -> [String] {
        let graph = diagram.graph
        var lines = ["graph \(name(graph.kind)) \(name(graph.direction))"]
        for (key, node) in graph.nodes {
            lines.append("node \(quoted(key)) id=\(quoted(node.id)) order=\(optional(graph.nodeOrder[key])) "
                + "label=\(quoted(node.label)) shape=\(name(node.shape)) "
                + "value=\(number(node.value)) icon=\(quoted(node.icon))")
        }
        lines.append("orders \(graph.nodeOrder.count)")
        lines += graph.edges.map(edge)
        lines += graph.subgraphs.map { subgraph in
            "subgraph \(quoted(subgraph.id)) label=\(quoted(subgraph.label)) "
                + "nodes=[\(list(subgraph.nodes))] "
                + "direction=\(subgraph.direction.map(name) ?? "-") icon=\(quoted(subgraph.icon))"
        }
        lines += entries(graph.classDefs).map { "classDef \($0) \(style($1))" }
        lines += entries(graph.nodeClasses).map { "nodeClasses \($0) [\(list($1))]" }
        lines += entries(graph.nodeStyles).map { "nodeStyle \($0) \(style($1))" }
        lines += entries(graph.subgraphStyles).map { "subgraphStyle \($0) \(style($1))" }
        lines += entries(graph.subgraphClasses).map { "subgraphClasses \($0) [\(list($1))]" }
        lines += entries(graph.nodeLinks).map { key, link in
            "link \(key) url=\(quoted(link.url)) title=\(quoted(link.title)) target=\(quoted(link.target))"
        }
        lines += graph.edgeStyles.sorted { $0.key < $1.key }.map { "edgeStyle \($0.key) \(style($0.value))" }
        if let style = graph.edgeStyleDefault { lines.append("edgeStyleDefault \(self.style(style))") }
        lines.append("other \(hasOnlyDumpedFields(graph) ? "0" : "not empty")")
        lines.append("init \(diagram.settings.map(value) ?? "-")")
        return lines
    }

    static func value(_ value: JSONValue) -> String {
        switch value {
        case .null: return "null"
        case let .bool(flag): return String(flag)
        case let .number(number): return hex(number == 0 ? 0 : number.bitPattern, digits: 16)
        case let .string(text): return quoted(text)
        case let .array(elements): return "[\(elements.map(self.value).joined(separator: ","))]"
        case let .object(members):
            return "{\(entries(members).map { "\($0):\(self.value($1))" }.joined(separator: ","))}"
        }
    }

    static func quoted(_ text: String?) -> String {
        guard let text else { return "-" }
        let content = text.unicodeScalars.map { scalar -> String in
            switch scalar {
            case "\"", "\\": return "\\\(scalar)"
            case " "..."~": return String(scalar)
            default: return "\\u{\(String(scalar.value, radix: 16))}"
            }
        }
        return "\"\(content.joined())\""
    }

    static func list(_ texts: [String]) -> String {
        texts.map(quoted).joined(separator: ",")
    }

    // MARK: Parts

    private static func edge(_ edge: Edge) -> String {
        "edge \(quoted(edge.from)) \(quoted(edge.to)) label=\(quoted(edge.label)) "
            + "start=\(quoted(edge.startLabel)) end=\(quoted(edge.endLabel)) directed=\(edge.directed) "
            + "arrows=\(edge.arrowStart),\(edge.arrowEnd) "
            + "kinds=\(edge.arrowStartKind.map(name) ?? "-"),\(edge.arrowEndKind.map(name) ?? "-") "
            + "decorations=\(edge.startDecoration.map(name) ?? "-"),\(edge.endDecoration.map(name) ?? "-") "
            + "style=\(name(edge.style))"
    }

    private static func style(_ style: NodeStyle) -> String {
        "fill=\(quoted(style.fill)) stroke=\(quoted(style.stroke)) text=\(quoted(style.textColor)) "
            + "width=\(number(style.strokeWidth)) dash=\(quoted(style.strokeDasharray)) "
            + "line=\(quoted(style.lineColor))"
    }

    private static func style(_ style: EdgeStyleOverride) -> String {
        "stroke=\(quoted(style.stroke)) width=\(number(style.strokeWidth)) "
            + "dash=\(quoted(style.dasharray)) label=\(quoted(style.labelColor))"
    }

    /// Whether every field without a line of its own in the dump is empty.
    private static func hasOnlyDumpedFields(_ graph: Graph) -> Bool {
        var dumped = Graph()
        dumped.kind = graph.kind
        dumped.direction = graph.direction
        dumped.nodes = graph.nodes
        dumped.nodeOrder = graph.nodeOrder
        dumped.edges = graph.edges
        dumped.subgraphs = graph.subgraphs
        dumped.classDefs = graph.classDefs
        dumped.nodeClasses = graph.nodeClasses
        dumped.nodeStyles = graph.nodeStyles
        dumped.subgraphStyles = graph.subgraphStyles
        dumped.subgraphClasses = graph.subgraphClasses
        dumped.nodeLinks = graph.nodeLinks
        dumped.edgeStyles = graph.edgeStyles
        dumped.edgeStyleDefault = graph.edgeStyleDefault
        return dumped == graph
    }

    // MARK: Formatting

    private static func entries<Value>(_ map: [String: Value]) -> [(String, Value)] {
        map.sorted { String.isOrderedBefore($0.key, $1.key) }.map { (quoted($0.key), $0.value) }
    }

    /// The name of an enumeration case with an upper-case first letter.
    private static func name<Value>(_ value: Value) -> String {
        let name = String(describing: value)
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    private static func optional(_ value: Int?) -> String {
        value.map(String.init) ?? "-"
    }

    private static func number(_ value: Float?) -> String {
        guard let value else { return "-" }
        return value.isNaN ? "nan" : hex(value.bitPattern, digits: 8)
    }

    private static func hex(_ value: some BinaryInteger, digits: Int) -> String {
        let text = String(value, radix: 16)
        return String(repeating: "0", count: max(0, digits - text.count)) + text
    }
}
