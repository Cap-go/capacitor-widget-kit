import Foundation

/// Derives a VoiceOver label for a rasterized template. The bitmap hides the SVG's text from accessibility,
/// so this reads the root `<title>` (a direct child of `<svg>`) when present, otherwise the visible `<text>`
/// content in document order. Comments are ignored, and character references are decoded once.
enum CapgoTemplateSvgAccessibility {
    // swiftlint:disable force_try
    private static let commentPattern = try! NSRegularExpression(pattern: #"<!--[\s\S]*?-->"#)
    // Group 1: CDATA content. Groups 2-4: closing slash, element name, attributes.
    private static let tokenPattern = try! NSRegularExpression(
        pattern: #"<!\[CDATA\[([\s\S]*?)\]\]>|<[?!][^>]*>|<(/?)([A-Za-z][\w:.-]*)((?:[^>"']|"[^"]*"|'[^']*')*)>"#
    )
    private static let referencePattern = try! NSRegularExpression(pattern: #"&(#[xX][0-9A-Fa-f]+|#[0-9]+|lt|gt|amp|quot|apos);"#)
    // swiftlint:enable force_try

    /// Element whose character data is being collected, and the depth it opened at.
    private struct Capture {
        let name: String
        let depth: Int
        var buffer = ""
    }

    private static let namedReferences = ["lt": "<", "gt": ">", "amp": "&", "quot": "\"", "apos": "'"]

    static func label(for svg: String) -> String? {
        let (title, texts) = extract(from: svg)
        if let title, !title.isEmpty {
            return title
        }
        let visible = texts.filter { !$0.isEmpty }
        return visible.isEmpty ? nil : visible.joined(separator: ", ")
    }

    /// Walks the markup once, tracking element depth, to find the root title and every `<text>` element.
    private static func extract(from svg: String) -> (title: String?, texts: [String]) {
        let markup = commentPattern.stringByReplacingMatches(
            in: svg,
            range: NSRange(location: 0, length: (svg as NSString).length),
            withTemplate: ""
        )
        let source = markup as NSString
        var depth = 0
        var cursor = 0
        var title: String?
        var texts: [String] = []
        var capture: Capture?

        for match in tokenPattern.matches(in: markup, range: NSRange(location: 0, length: source.length)) {
            let between = source.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            cursor = match.range.location + match.range.length
            capture?.buffer += decodeReferences(between)

            if match.range(at: 1).location != NSNotFound {
                capture?.buffer += source.substring(with: match.range(at: 1))
                continue
            }
            guard match.range(at: 3).location != NSNotFound else {
                continue
            }
            let name = source.substring(with: match.range(at: 3))
            let isClosing = match.range(at: 2).length > 0
            let isSelfClosing = source.substring(with: match.range(at: 4)).hasSuffix("/")

            if isClosing {
                depth -= 1
                if let current = capture, current.depth == depth, current.name == name {
                    let cleaned = collapseWhitespace(current.buffer)
                    if name == "title" {
                        title = title ?? cleaned
                    } else {
                        texts.append(cleaned)
                    }
                    capture = nil
                }
                continue
            }
            if isSelfClosing {
                continue
            }
            // The root <svg> sits at depth 0, so its direct children open at depth 1.
            if capture == nil, name == "text" || (name == "title" && depth == 1) {
                capture = Capture(name: name, depth: depth)
            }
            depth += 1
        }
        return (title, texts)
    }

    private static func collapseWhitespace(_ text: String) -> String {
        text.components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Decodes numeric and the five predefined XML references in a single pass, so `&#38;lt;` stays `&lt;`.
    private static func decodeReferences(_ text: String) -> String {
        let source = text as NSString
        var result = ""
        var cursor = 0
        for match in referencePattern.matches(in: text, range: NSRange(location: 0, length: source.length)) {
            result += source.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            cursor = match.range.location + match.range.length
            let reference = source.substring(with: match.range(at: 1))
            result += decode(reference) ?? source.substring(with: match.range)
        }
        result += source.substring(from: cursor)
        return result
    }

    private static func decode(_ reference: String) -> String? {
        if let named = namedReferences[reference] {
            return named
        }
        let isHex = reference.hasPrefix("#x") || reference.hasPrefix("#X")
        let digits = reference.dropFirst(isHex ? 2 : 1)
        guard let value = UInt32(digits, radix: isHex ? 16 : 10), let scalar = Unicode.Scalar(value) else {
            return nil
        }
        return String(Character(scalar))
    }
}
