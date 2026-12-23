package com.abdelhaq.quran.alkarim;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.util.TypedValue;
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
        for (int id : ids) updateOne(c, mgr, id);
        scheduleMidnight(c);
    }

    /** Launcher calls this after a user resizes an instance. */
    @Override
    public void onAppWidgetOptionsChanged(Context c, AppWidgetManager mgr, int id, Bundle options) {
        super.onAppWidgetOptionsChanged(c, mgr, id, options);
        updateOne(c, mgr, id);
    }

    private void updateOne(Context c, AppWidgetManager mgr, int id) {
        RemoteViews rv = new RemoteViews(c.getPackageName(), layout());
        try {
            JSONObject d = WidgetHub.data(c);
            JSONObject section = perDay()
                    ? WidgetHub.pickToday(d.optJSONArray(key()))
                    : d.optJSONObject(key());
            bind(c, rv, section);
        } catch (Exception ignored) {
        }
        applySize(c, mgr, rv, id);
        Intent launch = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (launch != null) {
            String target = "today".equals(key()) ? "prayer" : key();
            launch.putExtra("quran.widgetTarget", target);
            launch.setData(Uri.parse("quran-widget://open/" + target + "/" + id));
            rv.setOnClickPendingIntent(R.id.w_root, PendingIntent.getActivity(c, id, launch,
                    PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
        }
        mgr.updateAppWidget(id, rv);
    }

    /** Default responsive typography for the shared title / main / subtitle layouts. */
    protected void applySize(Context c, AppWidgetManager mgr, RemoteViews rv, int id) {
        Bundle options = mgr.getAppWidgetOptions(id);
        int width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250);
        int height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110);
        int big = Math.max(16, Math.min(28, Math.min(width / 11, height / 4)));
        int small = Math.max(10, Math.min(14, Math.min(width / 18, height / 8)));
        int padDp = Math.max(4, Math.min(12, Math.min(width, height) / 10));
        int pad = (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, padDp,
                c.getResources().getDisplayMetrics());
        rv.setViewPadding(R.id.w_root, pad, pad, pad, pad);
        rv.setTextViewTextSize(R.id.w_title, TypedValue.COMPLEX_UNIT_SP, small);
        rv.setTextViewTextSize(R.id.w_big, TypedValue.COMPLEX_UNIT_SP, big);
        rv.setTextViewTextSize(R.id.w_sub, TypedValue.COMPLEX_UNIT_SP, small);
        rv.setInt(R.id.w_big, "setMaxLines", 2);
        rv.setInt(R.id.w_sub, "setMaxLines", height < 150 ? 1 : 2);
        rv.setViewVisibility(R.id.w_sub, height < 120 ? android.view.View.GONE : android.view.View.VISIBLE);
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
