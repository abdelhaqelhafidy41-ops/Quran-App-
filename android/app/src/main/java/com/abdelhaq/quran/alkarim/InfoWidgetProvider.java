package com.abdelhaq.quran.alkarim;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;
import android.widget.RemoteViews;

import org.json.JSONObject;

import java.util.Calendar;

/**
 * أساس الويدجتات النصية: عنوان (w_title) ونص كبير (w_big) وسطر فرعي (w_sub).
 * كل صنف فرعي يحدّد التخطيط ومفتاح قسمه في JSON الويدجتات، وهل هو كائن واحد
 * أم مصفوفة أيام (يُختار منها عنصر اليوم). النصوص جاهزة من Dart.
 */
public abstract class InfoWidgetProvider extends AppWidgetProvider {
    protected abstract int layout();

    /** مفتاح القسم في JSON الويدجتات. */
    protected abstract String key();

    /** true: القسم مصفوفة عناصرها {day,...}؛ false: كائن واحد. */
    protected boolean perDay() {
        return false;
    }

    /** يملأ العناصر؛ [o] قسم هذا الويدجت أو null إن لم تصل بيانات بعد. */
    protected void bind(Context c, RemoteViews rv, JSONObject o) {
        if (o == null) {
            rv.setTextViewText(R.id.w_big, "افتح التطبيق");
            rv.setTextViewText(R.id.w_sub, "لتحديث بيانات الويدجت");
            return;
        }
        rv.setTextViewText(R.id.w_title, o.optString("title"));
        rv.setTextViewText(R.id.w_big, o.optString("big"));
        rv.setTextViewText(R.id.w_sub, o.optString("sub"));
    }

    @Override
    public void onUpdate(Context c, AppWidgetManager mgr, int[] ids) {
        RemoteViews rv = new RemoteViews(c.getPackageName(), layout());
        try {
            JSONObject d = WidgetHub.data(c);
            JSONObject section = perDay()
                    ? WidgetHub.pickToday(d.optJSONArray(key()))
                    : d.optJSONObject(key());
            bind(c, rv, section);
        } catch (Exception ignored) {
        }
        Intent launch = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (launch != null) {
            rv.setOnClickPendingIntent(R.id.w_root, PendingIntent.getActivity(c, 0, launch,
                    PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
        }
        for (int id : ids) mgr.updateAppWidget(id, rv);
        scheduleMidnight(c);
    }

    @Override
    public void onReceive(Context c, Intent intent) {
        super.onReceive(c, intent);
        if (WidgetHub.ACTION_MIDNIGHT.equals(intent.getAction())) {
            WidgetHub.refresh(c, getClass());
        }
    }

    /** منبّه بعد منتصف الليل لتبديل عنصر اليوم (آية/تاريخ/مواقيت). */
    private void scheduleMidnight(Context c) {
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        Calendar cal = Calendar.getInstance();
        cal.add(Calendar.DAY_OF_YEAR, 1);
        cal.set(Calendar.HOUR_OF_DAY, 0);
        cal.set(Calendar.MINUTE, 0);
        cal.set(Calendar.SECOND, 5);
        cal.set(Calendar.MILLISECOND, 0);
        Intent i = new Intent(c, getClass()).setAction(WidgetHub.ACTION_MIDNIGHT);
        PendingIntent pi = PendingIntent.getBroadcast(c,
                getClass().getName().hashCode() & 0x7fffffff, i,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        try {
            am.setAndAllowWhileIdle(AlarmManager.RTC, cal.getTimeInMillis(), pi);
        } catch (Exception ignored) {
        }
    }
}
