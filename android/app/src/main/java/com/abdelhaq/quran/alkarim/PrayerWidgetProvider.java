package com.abdelhaq.quran.alkarim;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;
import android.os.SystemClock;
import android.widget.RemoteViews;

import org.json.JSONArray;
import org.json.JSONObject;

/**
 * ويدجت «الصلاة القادمة»: اسمها ووقتها وعدّاد تنازلي، ويتحدّث لحظة دخول كل وقت.
 * مصدره قسم "prayers" (كل صلاة {name,time,clock}) وقسم "place" في JSON الويدجتات.
 */
public class PrayerWidgetProvider extends AppWidgetProvider {
    static final String ACTION_REFRESH = "com.abdelhaq.quran.alkarim.WIDGET_REFRESH";
    private static final int REQ_REFRESH = 4301;

    @Override
    public void onUpdate(Context context, AppWidgetManager mgr, int[] ids) {
        RemoteViews rv = build(context);
        for (int id : ids) mgr.updateAppWidget(id, rv);
        scheduleNext(context);
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        super.onReceive(context, intent);
        if (ACTION_REFRESH.equals(intent.getAction())) {
            WidgetHub.refresh(context, PrayerWidgetProvider.class);
        }
    }

    /** أول صلاة بعد الآن، أو null. */
    private static JSONObject next(Context c) {
        try {
            JSONArray arr = WidgetHub.data(c).optJSONArray("prayers");
            if (arr == null) return null;
            long now = System.currentTimeMillis();
            JSONObject best = null;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                long t = o.getLong("time");
                if (t > now && (best == null || t < best.getLong("time"))) best = o;
            }
            return best;
        } catch (Exception e) {
            return null;
        }
    }

    private static RemoteViews build(Context c) {
        RemoteViews rv = new RemoteViews(c.getPackageName(), R.layout.widget_prayer);
        JSONObject n = next(c);
        if (n == null) {
            rv.setTextViewText(R.id.w_label, "القرآن الكريم");
            rv.setTextViewText(R.id.w_name, "افتح التطبيق");
            rv.setTextViewText(R.id.w_place, "لتحديث المواقيت");
            rv.setTextViewText(R.id.w_time, "");
            rv.setChronometer(R.id.w_remaining, SystemClock.elapsedRealtime(), null, false);
        } else {
            try {
                long left = n.getLong("time") - System.currentTimeMillis();
                rv.setTextViewText(R.id.w_label, "الصلاة القادمة");
                rv.setTextViewText(R.id.w_name, n.getString("name"));
                rv.setTextViewText(R.id.w_place, WidgetHub.data(c).optString("place"));
                rv.setTextViewText(R.id.w_time, n.optString("clock", ""));
                rv.setChronometerCountDown(R.id.w_remaining, true);
                rv.setChronometer(R.id.w_remaining,
                        SystemClock.elapsedRealtime() + left, null, true);
            } catch (Exception ignored) {
            }
        }
        Intent launch = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (launch != null) {
            rv.setOnClickPendingIntent(R.id.w_root, PendingIntent.getActivity(c, 0, launch,
                    PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
        }
        return rv;
    }

    /** منبّه يحدّث الويدجت لحظة دخول وقت الصلاة القادمة. */
    private static void scheduleNext(Context c) {
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        Intent i = new Intent(c, PrayerWidgetProvider.class).setAction(ACTION_REFRESH);
        PendingIntent pi = PendingIntent.getBroadcast(c, REQ_REFRESH, i,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        JSONObject n = next(c);
        if (n == null) {
            am.cancel(pi);
            return;
        }
        try {
            am.setAndAllowWhileIdle(AlarmManager.RTC, n.getLong("time") + 2000, pi);
        } catch (Exception ignored) {
        }
    }
}
