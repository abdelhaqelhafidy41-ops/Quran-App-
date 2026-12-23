package com.abdelhaq.quran.alkarim;

import android.content.Context;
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
