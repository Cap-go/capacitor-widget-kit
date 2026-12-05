package app.capgo.widgetkit;

import static org.junit.Assert.assertArrayEquals;

import org.junit.Test;

public class CapgoTemplateSvgBitmapRendererTest {

    private static final int MAX_EDGE = CapgoTemplateSvgBitmapRenderer.DEFAULT_MAX_WIDGET_BITMAP_EDGE_PX;

    @Test
    public void portraitUsesMinWidthAndMaxHeight() {
        // Cover screen of a foldable: 4x2 cells reported as 300..360 dp wide and 140..180 dp tall.
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(300, 360, 140, 180, true, 2f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 600, 360 }, size);
    }

    @Test
    public void landscapeUsesMaxWidthAndMinHeight() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(300, 360, 140, 180, false, 2f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 720, 280 }, size);
    }

    @Test
    public void unfoldingToALargerCellProducesALargerBitmap() {
        final int[] folded = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(250, 280, 160, 180, true, 2.625f, 0, 0, 720, 360, MAX_EDGE);
        final int[] unfolded = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(330, 380, 190, 220, true, 2.625f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 656, 473 }, folded);
        assertArrayEquals(new int[] { 866, 578 }, unfolded);
    }

    @Test
    public void keepsTheTemplateAspectRatioInsideTheWidget() {
        // A square template in a wide widget is sized by the widget height, not stretched to its width.
        final int[] square = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(300, 300, 150, 150, true, 2f, 100, 100, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 300, 300 }, square);

        // A 2:1 template in a tall widget is sized by the widget width.
        final int[] wide = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(150, 150, 300, 300, true, 2f, 200, 100, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 300, 150 }, wide);
    }

    @Test
    public void capsTheLongestEdgeForLargeInnerScreens() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(700, 760, 400, 420, true, 3f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 1024, 614 }, size);
    }

    @Test
    public void fallsBackWhenTheLauncherHasNotReportedASize() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(0, 0, 0, 0, true, 2f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 720, 360 }, size);
    }

    @Test
    public void usesTheOtherBoundWhenOnlyOneIsReported() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(0, 320, 0, 160, true, 1f, 0, 0, 720, 360, MAX_EDGE);
        assertArrayEquals(new int[] { 320, 160 }, size);
    }

    @Test
    public void neverReturnsAnEmptyBitmap() {
        final int[] size = CapgoTemplateSvgBitmapRenderer.widgetBitmapSize(0, 0, 0, 0, true, 0f, 0, 0, 0, 0, MAX_EDGE);
        assertArrayEquals(new int[] { 1, 1 }, size);
    }
}
