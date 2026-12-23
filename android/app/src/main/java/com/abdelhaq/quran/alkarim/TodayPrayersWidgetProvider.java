package com.abdelhaq.quran.alkarim;

import android.appwidget.AppWidgetManager;
import android.content.Context;
import android.os.Bundle;
import android.util.TypedValue;
import android.widget.RemoteViews;

import org.json.JSONArray;
import org.json.JSONObject;

/** ويدجت مواقيت اليوم الست (الفجر…العشاء) مع المكان؛ عنصر لكل يوم. */
public class TodayPrayersWidgetProvider extends InfoWidgetProvider {
    private static final int[] NAMES = {
            R.id.w_n0, R.id.w_n1, R.id.w_n2, R.id.w_n3, R.id.w_n4, R.id.w_n5};
    private static final int[] TIMES = {
            R.id.w_t0, R.id.w_t1, R.id.w_t2, R.id.w_t3, R.id.w_t4, R.id.w_t5};

    @Override
    protected int layout() {
        return R.layout.widget_today;
    }

    @Override
    protected String key() {
        return "today";
    }

    @Override
    protected boolean perDay() {
        return true;
    }

    @Override
    protected void applySize(Context c, AppWidgetManager mgr, RemoteViews rv, int id) {
        Bundle options = mgr.getAppWidgetOptions(id);
        int width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 300);
        int height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 100);
        int titleSize = Math.max(10, Math.min(14, Math.min(width / 26, height / 8)));
        int timeSize = Math.max(12, Math.min(16, Math.min(width / 24, height / 7)));
        int nameSize = Math.max(9, timeSize - 2);
        int padDp = Math.max(8, Math.min(14, Math.min(width, height) / 10));
        int pad = (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, padDp,
                c.getResources().getDisplayMetrics());
        rv.setViewPadding(R.id.w_root, pad, pad, pad, pad);
        rv.setTextViewTextSize(R.id.w_title, TypedValue.COMPLEX_UNIT_SP, titleSize);
        for (int viewId : NAMES) rv.setTextViewTextSize(viewId, TypedValue.COMPLEX_UNIT_SP, nameSize);
        for (int viewId : TIMES) rv.setTextViewTextSize(viewId, TypedValue.COMPLEX_UNIT_SP, timeSize);
    }

    @Override
    protected void bind(Context c, RemoteViews rv, JSONObject o) {
        if (o == null) {
            rv.setTextViewText(R.id.w_title, "افتح التطبيق لتحديث المواقيت");
            return;
        }
        rv.setTextViewText(R.id.w_title, o.optString("title"));
        JSONArray items = o.optJSONArray("items");
        if (items == null) return;
        for (int i = 0; i < NAMES.length && i < items.length(); i++) {
            JSONObject it = items.optJSONObject(i);
            if (it == null) continue;
            rv.setTextViewText(NAMES[i], it.optString("name"));
            rv.setTextViewText(TIMES[i], it.optString("clock"));
        }
    }
}
