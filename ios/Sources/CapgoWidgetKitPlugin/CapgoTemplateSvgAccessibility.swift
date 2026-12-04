import Foundation

/// Derives a VoiceOver label for a rasterized template. The bitmap hides the SVG's text from accessibility,
/// so this reads the root `<title>` (a direct child of `<svg>`) when present, otherwise the rendered `<text>`
/// content in document order. Markup that does not parse as XML gets no label and is treated as decorative.
enum CapgoTemplateSvgAccessibility {
    static func label(for svg: String) -> String? {
        guard let data = svg.data(using: .utf8) else {
            return nil
        }
        let collector = LabelCollector()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = collector
        guard parser.parse() else {
            return nil
        }
        if let title = collector.rootTitle, !title.isEmpty {
            return title
        }
        let texts = collector.texts.filter { !$0.isEmpty }
        return texts.isEmpty ? nil : texts.joined(separator: ", ")
    }
}

/// SAX delegate that collects the root title and the character data of rendered text elements.
private final class LabelCollector: NSObject, XMLParserDelegate {
    /// Elements whose subtree is never rendered as visible text.
    private static let hiddenElements: Set<String> = [
        "defs", "symbol", "clipPath", "mask", "pattern", "marker", "title", "desc", "metadata"
    ]

    private(set) var rootTitle: String?
    private(set) var texts: [String] = []

    private var depth = 0
    /// Depth of the outermost non-rendered element currently open, if any.
    private var hiddenDepth: Int?
    private var titleCapture: (depth: Int, buffer: String)?
    private var textCapture: (depth: Int, buffer: String)?

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        let name = localName(elementName)
        defer { depth += 1 }
        guard hiddenDepth == nil else {
            return
        }
        // The root <svg> opens at depth 0, so its direct children open at depth 1.
        if name == "title", depth == 1, rootTitle == nil, titleCapture == nil, textCapture == nil {
            titleCapture = (depth, "")
            return
        }
        let isDisplayNone = attributeDict["display"]?.trimmingCharacters(in: .whitespaces) == "none"
        if Self.hiddenElements.contains(name) || isDisplayNone {
            hiddenDepth = depth
            return
        }
        if name == "text", textCapture == nil {
            textCapture = (depth, "")
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        depth -= 1
        if hiddenDepth == depth {
            hiddenDepth = nil
        } else if let capture = titleCapture, capture.depth == depth {
            rootTitle = collapseWhitespace(capture.buffer)
            titleCapture = nil
        } else if let capture = textCapture, capture.depth == depth {
            texts.append(collapseWhitespace(capture.buffer))
            textCapture = nil
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        append(string)
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        append(String(data: CDATABlock, encoding: .utf8) ?? "")
    }

    private func append(_ string: String) {
        guard hiddenDepth == nil else {
            return
        }
        if titleCapture != nil {
            titleCapture?.buffer += string
        } else if textCapture != nil {
            textCapture?.buffer += string
        }
    }

    private func localName(_ name: String) -> String {
        name.split(separator: ":").last.map(String.init) ?? name
    }

    private func collapseWhitespace(_ text: String) -> String {
        text.components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
