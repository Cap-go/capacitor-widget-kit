package app.capgo.widgetkit;

import static org.junit.Assert.assertArrayEquals;

import org.junit.Test;

public class CapgoTemplateSvgBitmapRendererTest {

    private static final int MAX_EDGE = CapgoTemplateSvgBitmapRenderer.DEFAULT_MAX_WIDGET_BITMAP_EDGE_PX;

    @Test
    public void usesTheLargestReportedBounds() {
        // 4x2 cells reported as 300..360 dp wide and 140..180 dp tall (portrait and landscape).
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(300, 360, 140, 180, 2f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 720, 360 }, size);
    }

    @Test
    public void coversTheInnerScreenWhenBoundsSpanBothFoldableDisplays() {
        // Android 12+ launchers can report the cover (250x180, 360x140) and inner (600x500, 760x400)
        // sizes together: min 250x140, max 760x500. A square template must get a bitmap sized for the
        // inner screen, not the 250 dp cover width.
        final int[] square = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(250, 760, 140, 500, 1f, 100, 100, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 500, 500 }, square);
    }

    @Test
    public void unfoldingToALargerCellProducesALargerBitmap() {
        final int[] folded = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(250, 280, 160, 180, 2.625f, 0, 0, 720, 360, MAX_EDGE);
        final int[] unfolded = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(330, 380, 190, 220, 2.625f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 735, 473 }, folded);
        assertArrayEquals(new int[] { 998, 578 }, unfolded);
    }

    @Test
    public void keepsTheTemplateAspectRatioInsideTheWidget() {
        // A square template in a wide widget is sized by the widget height, not stretched to its width.
        final int[] square = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(300, 300, 150, 150, 2f, 100, 100, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 300, 300 }, square);

        // A 2:1 template in a tall widget is sized by the widget width.
        final int[] wide = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(150, 150, 300, 300, 2f, 200, 100, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 300, 150 }, wide);
    }

    @Test
    public void capsTheLongestEdgeForLargeInnerScreens() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(700, 760, 400, 420, 3f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 1024, 566 }, size);
    }

    @Test
    public void fallsBackWhenTheLauncherHasNotReportedASize() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(0, 0, 0, 0, 2f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 720, 360 }, size);
    }

    @Test
    public void usesTheMinBoundsWhenNoMaxIsReported() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(320, 0, 160, 0, 1f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 320, 160 }, size);
    }

    @Test
    public void neverReturnsAnEmptyBitmap() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(0, 0, 0, 0, 0f, 0, 0, 0, 0, MAX_EDGE);
        assertArrayEquals(new int[] { 1, 1 }, size);
    }
}
