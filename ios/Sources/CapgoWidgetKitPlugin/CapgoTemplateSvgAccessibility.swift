import Foundation

/// Derives a VoiceOver label for a rasterized template. The bitmap hides the SVG's text from accessibility,
/// so this reads the root `<title>` (a direct child of `<svg>`) when present, otherwise the text that
/// `CapgoTemplateSvgRenderer` actually draws, in document order. Markup that does not parse as XML gets no
/// label and is treated as decorative.
///
/// The text rules mirror SwiftDraw 0.29, which rasterizes the templates:
/// - a `<text>` is drawn only when every ancestor is `svg`, `g`, `a` or `switch`, and inside a `switch`
///   only its first child element is drawn (`defs`, `symbol`, `clipPath`, `mask`, `pattern`, `marker`,
///   `title`, `desc`, `metadata` and unknown elements never draw their text);
/// - a `<text>` draws its own character data, or, when that is blank, its first `<tspan>`; other tspans
///   are not drawn;
/// - `display` and `visibility` are not applied to text, so they do not hide it from the label either.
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

/// SAX delegate that collects the root title and the text the renderer draws.
private final class LabelCollector: NSObject, XMLParserDelegate {
    /// Containers whose children the renderer draws.
    private static let drawingContainers: Set<String> = ["svg", "g", "a", "switch"]

    private struct Frame {
        let name: String
        /// Whether this element's child elements are drawn.
        let drawsChildren: Bool
        var childElementCount = 0
    }

    private struct TextCapture {
        let depth: Int
        var ownText = ""
        /// Depth of the first tspan while it is open.
        var firstTspanDepth: Int?
        var firstTspanText = ""
        var sawTspan = false
    }

    private(set) var rootTitle: String?
    private(set) var texts: [String] = []

    private var frames: [Frame] = []
    private var titleDepth: Int?
    private var titleText = ""
    private var textCapture: TextCapture?

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        let name = localName(elementName)
        let depth = frames.count
        var drawn = true
        if let parentIndex = frames.indices.last {
            let parent = frames[parentIndex]
            drawn = parent.drawsChildren && (parent.name != "switch" || parent.childElementCount == 0)
            frames[parentIndex].childElementCount += 1
        } else {
            drawn = name == "svg"
        }

        if var capture = textCapture {
            if name == "tspan", depth == capture.depth + 1, !capture.sawTspan {
                capture.sawTspan = true
                capture.firstTspanDepth = depth
            }
            textCapture = capture
        } else if name == "title", depth == 1, rootTitle == nil, titleDepth == nil {
            titleDepth = depth
        } else if name == "text", drawn {
            textCapture = TextCapture(depth: depth)
        }

        frames.append(Frame(name: name, drawsChildren: drawn && Self.drawingContainers.contains(name)))
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        _ = frames.popLast()
        let depth = frames.count
        if titleDepth == depth {
            rootTitle = collapseWhitespace(titleText)
            titleDepth = nil
        } else if let capture = textCapture, capture.depth == depth {
            let own = collapseWhitespace(capture.ownText)
            texts.append(own.isEmpty ? collapseWhitespace(capture.firstTspanText) : own)
            textCapture = nil
        } else if textCapture?.firstTspanDepth == depth {
            // Later tspans open at the same depth and are not drawn.
            textCapture?.firstTspanDepth = nil
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        append(string)
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        append(String(data: CDATABlock, encoding: .utf8) ?? "")
    }

    /// Character data belongs to the innermost open element only, as in SwiftDraw's DOM parser.
    private func append(_ string: String) {
        let innermost = frames.count - 1
        if titleDepth == innermost {
            titleText += string
        } else if textCapture?.depth == innermost {
            textCapture?.ownText += string
        } else if let tspanDepth = textCapture?.firstTspanDepth, tspanDepth == innermost {
            textCapture?.firstTspanText += string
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
