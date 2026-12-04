import XCTest
@testable import CapgoWidgetKitShared

final class CapgoTemplateSvgAccessibilityTests: XCTestCase {
    func testAccessibilityLabelPrefersTitle() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg"><title>Rest  timer</title>\
        <text x="0" y="10">1:30</text></svg>
        """

        XCTAssertEqual(CapgoTemplateSvgAccessibility.label(for: svg), "Rest timer")
    }

    func testAccessibilityLabelJoinsVisibleTextAndDecodesEntities() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg">\
        <text x="0" y="10" font-weight="700">Bench <tspan>press</tspan></text>\
        <text x="0" y="30">Set 2 &amp; 3 &#8212; Pr&#xE9;cis</text></svg>
        """

        XCTAssertEqual(
            CapgoTemplateSvgAccessibility.label(for: svg),
            "Bench press, Set 2 & 3 \u{2014} Pr\u{E9}cis"
        )
    }

    func testAccessibilityLabelIgnoresNestedTitlesAndComments() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg"><g><title>Icon</title></g>\
        <!-- <text>Draft</text> --><text x="0" y="10">Ready</text></svg>
        """

        XCTAssertEqual(CapgoTemplateSvgAccessibility.label(for: svg), "Ready")
    }

    func testAccessibilityLabelKeepsAdjacentTextAndDecodesReferencesOnce() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg">\
        <text x="0" y="10">Re<tspan>st</tspan></text>\
        <text x="0" y="30">&#38;lt; &lt; <![CDATA[a&amp;b]]></text></svg>
        """

        XCTAssertEqual(CapgoTemplateSvgAccessibility.label(for: svg), "Rest, &lt; < a&amp;b")
    }

    func testAccessibilityLabelKeepsCommentLikeCdataText() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg"><text x="0" y="10"><![CDATA[<!--Ready-->]]></text></svg>
        """

        XCTAssertEqual(CapgoTemplateSvgAccessibility.label(for: svg), "<!--Ready-->")
    }

    func testAccessibilityLabelSkipsTitleAndDescInsideText() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg">\
        <text x="0" y="10">Ready<title>Tooltip</title><desc>Details</desc><tspan>!</tspan></text></svg>
        """

        XCTAssertEqual(CapgoTemplateSvgAccessibility.label(for: svg), "Ready!")
    }

    func testAccessibilityLabelSkipsNonRenderedText() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg">\
        <defs><text id="unused">Draft</text></defs>\
        <symbol id="s"><text>Symbol</text></symbol>\
        <clipPath id="c"><text>Clip</text></clipPath>\
        <mask id="m"><text>Mask</text></mask>\
        <metadata><text>Meta</text></metadata>\
        <g display="none"><text>Hidden</text></g>\
        <text x="0" y="10">Ready</text></svg>
        """

        XCTAssertEqual(CapgoTemplateSvgAccessibility.label(for: svg), "Ready")
    }

    func testAccessibilityLabelSkipsInlineStyleDisplayNone() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg">\
        <g style="fill: red; display:none"><text>Draft</text></g>\
        <g display="none" style="display: inline"><text>Shown</text></g>\
        <text x="0" y="10">Ready</text></svg>
        """

        XCTAssertEqual(CapgoTemplateSvgAccessibility.label(for: svg), "Shown, Ready")
    }

    func testAccessibilityLabelSkipsInheritedVisibilityHidden() {
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg">\
        <g style="visibility: hidden"><text>Draft</text><text>Re<tspan visibility="visible">ady</tspan></text></g>\
        <text visibility="hidden" style="visibility:visible">Go</text></svg>
        """

        XCTAssertEqual(CapgoTemplateSvgAccessibility.label(for: svg), "ady, Go")
    }

    func testAccessibilityLabelIsNilForMalformedMarkup() {
        XCTAssertNil(CapgoTemplateSvgAccessibility.label(for: "<svg><text>Ready</svg>"))
    }

    func testAccessibilityLabelIsNilWithoutText() {
        XCTAssertNil(CapgoTemplateSvgAccessibility.label(for: #"<svg viewBox="0 0 10 10"><rect width="10" height="10"/></svg>"#))
    }
}
