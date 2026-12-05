package app.capgo.widgetkit;

import android.appwidget.AppWidgetManager;
import android.content.Context;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.os.Bundle;
import com.caverock.androidsvg.SVG;
import org.json.JSONObject;

public final class CapgoTemplateSvgBitmapRenderer {

    /**
     * Longest bitmap edge produced for a home screen widget. RemoteViews bitmaps count against the
     * launcher's IPC memory budget, so a widget stretched across an unfolded inner screen must not
     * produce a full-resolution bitmap.
     */
    public static final int DEFAULT_MAX_WIDGET_BITMAP_EDGE_PX = 1024;

    private CapgoTemplateSvgBitmapRenderer() {}

    public static Bitmap render(final JSONObject layout, final int targetWidthPx, final int targetHeightPx) throws Exception {
        final String svgMarkup = layout.optString("svg", "");
        final SVG svg = SVG.getFromString(svgMarkup);
        svg.setDocumentWidth("100%");
        svg.setDocumentHeight("100%");

        final int width = Math.max(1, targetWidthPx);
        final int height = Math.max(1, targetHeightPx);
        final Bitmap bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888);
        final Canvas canvas = new Canvas(bitmap);
        svg.renderToCanvas(canvas);
        return bitmap;
    }

    /**
     * Renders the template for the widget's current size. Launchers report a new size through
     * {@code onAppWidgetOptionsChanged} when the widget is resized, the device rotates, or a foldable
     * switches between its cover and inner screens; call this again from there so the bitmap follows
     * the new cell size instead of a size fixed at install time.
     */
    public static Bitmap renderForWidget(
        final Context context,
        final AppWidgetManager appWidgetManager,
        final int appWidgetId,
        final JSONObject layout,
        final int fallbackWidthPx,
        final int fallbackHeightPx
    ) throws Exception {
        final Bundle options = appWidgetManager.getAppWidgetOptions(appWidgetId);
        final boolean portrait = context.getResources().getConfiguration().orientation != Configuration.ORIENTATION_LANDSCAPE;
        final int[] size = widgetBitmapSize(
            options != null ? options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) : 0,
            options != null ? options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0) : 0,
            options != null ? options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) : 0,
            options != null ? options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) : 0,
            portrait,
            context.getResources().getDisplayMetrics().density,
            layout.optDouble("width", 0d),
            layout.optDouble("height", 0d),
            fallbackWidthPx,
            fallbackHeightPx,
            DEFAULT_MAX_WIDGET_BITMAP_EDGE_PX
        );
        return render(layout, size[0], size[1]);
    }

    /**
     * Computes the bitmap size for a widget from its reported option bounds (in dp).
     *
     * <p>Android reports a widget as {@code minWidth x maxHeight} in portrait and
     * {@code maxWidth x minHeight} in landscape. When the launcher reports nothing yet, the fallback
     * size is used. When the template reports its own size, the result takes the template's aspect
     * ratio and is the largest such size that fits the widget, so the SVG is not letterboxed twice.
     * The result is scaled down so that neither edge exceeds {@code maxEdgePx}.
     *
     * @return {@code [widthPx, heightPx]}, both at least 1.
     */
    public static int[] widgetBitmapSize(
        final int minWidthDp,
        final int maxWidthDp,
        final int minHeightDp,
        final int maxHeightDp,
        final boolean portrait,
        final float density,
        final double templateWidth,
        final double templateHeight,
        final int fallbackWidthPx,
        final int fallbackHeightPx,
        final int maxEdgePx
    ) {
        final int widthDp = portrait ? firstPositive(minWidthDp, maxWidthDp) : firstPositive(maxWidthDp, minWidthDp);
        final int heightDp = portrait ? firstPositive(maxHeightDp, minHeightDp) : firstPositive(minHeightDp, maxHeightDp);
        final float scale = density > 0f ? density : 1f;

        double width = widthDp > 0 && heightDp > 0 ? widthDp * scale : fallbackWidthPx;
        double height = widthDp > 0 && heightDp > 0 ? heightDp * scale : fallbackHeightPx;
        width = Math.max(1d, width);
        height = Math.max(1d, height);

        if (templateWidth > 0d && templateHeight > 0d && !Double.isNaN(templateWidth) && !Double.isNaN(templateHeight)) {
            final double templateAspect = templateWidth / templateHeight;
            if (width / height > templateAspect) {
                width = height * templateAspect;
            } else {
                height = width / templateAspect;
            }
        }

        if (maxEdgePx > 0) {
            final double longest = Math.max(width, height);
            if (longest > maxEdgePx) {
                final double ratio = maxEdgePx / longest;
                width *= ratio;
                height *= ratio;
            }
        }

        return new int[] { Math.max(1, (int) Math.round(width)), Math.max(1, (int) Math.round(height)) };
    }

    private static int firstPositive(final int preferred, final int fallback) {
        return preferred > 0 ? preferred : Math.max(0, fallback);
    }
}
