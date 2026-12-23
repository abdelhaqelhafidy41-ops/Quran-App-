package com.abdelhaq.quran.alkarim;

import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;

import org.json.JSONArray;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/**
 * مخزن بيانات الويدجتات. التطبيق يدفع JSON واحدًا (AppBridge.setWidgetData) فيه كل
 * الأقسام مُنسَّقة نصًّا جاهزًا للعرض، وكل ويدجت يقرأ قسمه فقط.
 * الأقسام ذات الأيام (آية اليوم، الهجري، مواقيت اليوم) تُدفع لعدة أيام قدّام،
 * فيبقى الويدجت صحيحًا بعد منتصف الليل حتى لو لم يُفتح التطبيق.
 */
final class WidgetHub {
    static final String ACTION_MIDNIGHT = "com.abdelhaq.quran.alkarim.WIDGET_MIDNIGHT";
    private static final String PREFS = "prayer_widget";

    private static final Class<?>[] ALL = {
            PrayerWidgetProvider.class,
            TodayPrayersWidgetProvider.class,
            WirdWidgetProvider.class,
            LastReadWidgetProvider.class,
            StatsWidgetProvider.class,
            HijriWidgetProvider.class,
            AyahWidgetProvider.class,
    };

    private WidgetHub() {
    }

    static void save(Context c, String json) {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("json", json == null ? "{}" : json).apply();
        refreshAll(c);
    }

    static JSONObject data(Context c) {
        try {
            return new JSONObject(
                    c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("json", "{}"));
        } catch (Exception e) {
            return new JSONObject();
        }
    }

    /** مفتاح اليوم بتوقيت الهاتف (yyyy-MM-dd)، كما تكتبه Dart. */
    static String today() {
        return new SimpleDateFormat("yyyy-MM-dd", Locale.US).format(new Date());
    }

    /** عنصر المصفوفة الذي day فيه هو اليوم، أو null. */
    static JSONObject pickToday(JSONArray arr) {
        if (arr == null) return null;
        String t = today();
        for (int i = 0; i < arr.length(); i++) {
            JSONObject o = arr.optJSONObject(i);
            if (o != null && t.equals(o.optString("day"))) return o;
        }
        return null;
    }

    static void refreshAll(Context c) {
        for (Class<?> k : ALL) refresh(c, k);
    }

    /** يطلب من الويدجتات الموضوعة من الصنف [k] أن تعيد رسم نفسها. */
    static void refresh(Context c, Class<?> k) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        int[] ids = m.getAppWidgetIds(new ComponentName(c, k));
        if (ids == null || ids.length == 0) return;
        Intent i = new Intent(c, k)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids);
        c.sendBroadcast(i);
    }
}
