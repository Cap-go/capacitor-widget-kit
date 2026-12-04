import XCTest
@testable import CapgoWidgetKitShared
#if canImport(UIKit)
import UIKit
#endif

/// The label must name exactly the text `CapgoTemplateSvgRenderer` (SwiftDraw 0.29) draws.
final class CapgoTemplateSvgAccessibilityTests: XCTestCase {
    private func label(_ body: String) -> String? {
        CapgoTemplateSvgAccessibility.label(for: #"<svg xmlns="http://www.w3.org/2000/svg">"# + body + "</svg>")
    }

    func testAccessibilityLabelPrefersRootTitle() {
        XCTAssertEqual(label(#"<title>Rest  timer</title><text x="0" y="10">1:30</text>"#), "Rest timer")
    }

    func testAccessibilityLabelJoinsTextElementsAndDecodesEntities() {
        let body = #"<text x="0" y="10" font-weight="700">Bench press</text>"#
            + #"<text x="0" y="30">Set 2 &amp; 3 &#8212; Pr&#xE9;cis</text>"#

        XCTAssertEqual(label(body), "Bench press, Set 2 & 3 \u{2014} Pr\u{E9}cis")
    }

    func testAccessibilityLabelIgnoresNestedTitlesAndComments() {
        XCTAssertEqual(label(#"<g><title>Icon</title></g><!-- <text>Draft</text> --><text>Ready</text>"#), "Ready")
    }

    func testAccessibilityLabelDecodesReferencesOnceAndKeepsCdata() {
        XCTAssertEqual(label(#"<text>&#38;lt; &lt; <![CDATA[a&amp;b]]></text>"#), "&lt; < a&amp;b")
        XCTAssertEqual(label(#"<text><![CDATA[<!--Ready-->]]></text>"#), "<!--Ready-->")
    }

    func testAccessibilityLabelReadsOnlyTheTspanTheRendererDraws() {
        // Own character data wins; tspans are not drawn alongside it.
        XCTAssertEqual(label(#"<text>Re<tspan>st</tspan></text>"#), "Re")
        // Blank own text: only the first tspan is drawn.
        XCTAssertEqual(label(#"<text> <tspan>Rest</tspan><tspan>Ignored</tspan></text>"#), "Rest")
    }

    func testAccessibilityLabelSkipsTitleAndDescInsideText() {
        XCTAssertEqual(label(#"<text>Re<title>Tooltip</title><desc>Details</desc>ady</text>"#), "Ready")
    }

    func testAccessibilityLabelSkipsTextTheRendererDoesNotDraw() {
        let body = #"<defs><text id="unused">Draft</text></defs>"#
            + #"<symbol id="s"><text>Symbol</text></symbol>"#
            + #"<clipPath id="c"><text>Clip</text></clipPath>"#
            + #"<mask id="m"><text>Mask</text></mask>"#
            + #"<metadata><text>Meta</text></metadata>"#
            + #"<foo><text>Unknown</text></foo>"#
            + #"<switch><rect width="1" height="1"/><text>Second</text></switch>"#
            + #"<switch><text>First</text><text>Other</text></switch>"#
            + ##"<a href="#x"><g><text>Ready</text></g></a>"##

        XCTAssertEqual(label(body), "First, Ready")
    }

    func testAccessibilityLabelKeepsDisplayAndVisibilityHiddenTextTheRendererStillDraws() {
        let body = #"<g display="none"><text>Draft</text></g>"#
            + #"<g style="display:none"><text>Inline</text></g>"#
            + #"<text style="visibility:hidden">Ready</text>"#

        XCTAssertEqual(label(body), "Draft, Inline, Ready")
    }

    func testAccessibilityLabelIsNilForMalformedMarkup() {
        XCTAssertNil(CapgoTemplateSvgAccessibility.label(for: "<svg><text>Ready</svg>"))
    }

    func testAccessibilityLabelIsNilWithoutText() {
        XCTAssertNil(label(#"<rect width="10" height="10"/>"#))
    }

    #if canImport(UIKit)
    /// Guards the parity assumptions above: if SwiftDraw starts honouring these, the label rules must follow.
    func testRendererDrawsTheTextTheLabelReads() throws {
        let text = #"<text x="0" y="30" font-size="30">Rest</text>"#
        let drawn = try inkCount(text)
        XCTAssertGreaterThan(drawn, 0)
        XCTAssertEqual(try inkCount(#"<g display="none">"# + text + "</g>"), drawn)
        XCTAssertEqual(try inkCount(#"<g style="visibility:hidden">"# + text + "</g>"), drawn)
        XCTAssertEqual(try inkCount(#"<text x="0" y="30" font-size="30">Re<tspan>st</tspan></text>"#),
                       try inkCount(#"<text x="0" y="30" font-size="30">Re</text>"#))
        XCTAssertEqual(try inkCount(#"<symbol id="s">"# + text + "</symbol>"), 0)
        XCTAssertEqual(try inkCount(#"<switch><rect width="0" height="0"/>"# + text + "</switch>"), 0)
    }

    private func inkCount(_ body: String) throws -> Int {
        let svg = #"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 40">"# + body + "</svg>"
        let image = try XCTUnwrap(CapgoTemplateSvgRenderer.render(svg: svg, size: CGSize(width: 200, height: 40), scale: 1))
        let cgImage = try XCTUnwrap(image.cgImage)
        let width = cgImage.width
        let height = cgImage.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = try XCTUnwrap(CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        return stride(from: 3, to: pixels.count, by: 4).filter { pixels[$0] > 0 }.count
    }
    #endif
}
