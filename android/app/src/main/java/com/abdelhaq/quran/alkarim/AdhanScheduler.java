package com.abdelhaq.quran.alkarim;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;

import org.json.JSONArray;
import org.json.JSONObject;

/**
 * جدولة تنبيهات الأذان والتذكير بـ AlarmManager. القائمة المجدولة تُحفظ في
 * SharedPreferences لإعادة جدولتها بعد إعادة تشغيل الجهاز ({@link BootReceiver}).
 * كل عنصر: {time, title, body, kind: adhan|reminder, when}.
 * time وقت إطلاق المنبّه، وwhen وقت الصلاة (للتذكير يختلف عن time).
 */
final class AdhanScheduler {
    static final String ACTION = "com.abdelhaq.quran.alkarim.ADHAN";
    static final String KIND_ADHAN = "adhan";
    static final String KIND_REMINDER = "reminder";
    /** تذكير عام (ورد/كهف/صيام)؛ حقل sub (٠–٧) يميّز النوع داخل الدقيقة الواحدة. */
    static final String KIND_NOTE = "note";
    /** تكرار تذكير بالصلاة بعد الأذان إن لم تُؤكَّد؛ sub = رقم المحاولة (١–٦). */
    static final String KIND_REPEAT = "repeat";
    private static final String PREFS = "adhan_alarms";
    private static final String KEY = "items";

    private AdhanScheduler() {
    }

    private static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    private static AlarmManager manager(Context c) {
        return (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
    }

    /** هل يسمح النظام بمنبّهات دقيقة؟ (أندرويد 12+ يتطلب إذنًا خاصًا). */
    static boolean canExact(Context c) {
        if (Build.VERSION.SDK_INT < 31) return true;
        AlarmManager am = manager(c);
        return am != null && am.canScheduleExactAlarms();
    }

    /** يستبدل كل التنبيهات المجدولة بهذه القائمة. */
    static void scheduleAll(Context c, JSONArray items) {
        cancelAll(c);
        prefs(c).edit().putString(KEY, items.toString()).apply();
        arm(c, items);
    }

    /** إعادة جدولة المحفوظ (بعد إقلاع الجهاز أو تحديث التطبيق). */
    static void rearmFromPrefs(Context c) {
        try {
            arm(c, new JSONArray(prefs(c).getString(KEY, "[]")));
        } catch (Exception ignored) {
        }
    }

    static void cancelAll(Context c) {
        AlarmManager am = manager(c);
        try {
            JSONArray old = new JSONArray(prefs(c).getString(KEY, "[]"));
            for (int i = 0; i < old.length(); i++) {
                JSONObject o = old.getJSONObject(i);
                long t = o.getLong("time");
                String kind = o.optString("kind", KIND_ADHAN);
                int sub = o.optInt("sub", 0);
                if (am != null) {
                    if (!o.has("kind")) {
                        // عنصر من نسخة سابقة كان معرّفه الدقيقة منذ 1970 مباشرة.
                        int legacy = (int) ((t / 60000L) % 2000000000L);
                        am.cancel(pending(c, legacy, KIND_ADHAN, "", "", t));
                    }
                    am.cancel(pending(c, idOf(t, kind, sub), kind, "", "", t));
                }
            }
        } catch (Exception ignored) {
        }
        prefs(c).edit().remove(KEY).apply();
    }

    private static void arm(Context c, JSONArray items) {
        AlarmManager am = manager(c);
        if (am == null) return;
        boolean exact = canExact(c);
        long now = System.currentTimeMillis();
        for (int i = 0; i < items.length(); i++) {
            try {
                JSONObject o = items.getJSONObject(i);
                long t = o.getLong("time");
                if (t <= now) continue;
                String kind = o.optString("kind", KIND_ADHAN);
                long when = o.optLong("when", t);
                PendingIntent pi = pending(c, idOf(t, kind, o.optInt("sub", 0)), kind,
                        o.optString("title"), o.optString("body"), when);
                if (exact) {
                    try {
                        am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi);
                    } catch (SecurityException e) {
                        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi);
                    }
                } else {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi);
                }
            } catch (Exception ignored) {
            }
        }
    }

    /**
     * معرّف التنبيه: الدقيقة منذ 1970 مضروبة في 2، والتذكير +1، فيبقى كل
     * أذان وتذكير فريدًا حتى لو تطابق وقتاهما. التذكيرات العامة (note) في نطاق
     * منفصل فوق مليار: الدقيقة × 8 + sub، فلا تتعارض مع بعضها أو مع ما سبق.
     */
    private static int idOf(long timeMs, String kind, int sub) {
        long minute = timeMs / 60000L;
        if (KIND_REPEAT.equals(kind)) {
            // نطاق التكرار فوق مليارين: الدقيقة × 8 + sub (رقم المحاولة).
            return 2000000000 + (int) (minute % 100000000L) * 8 + (sub & 7);
        }
        if (KIND_NOTE.equals(kind)) {
            return 1000000000 + (int) (minute % 100000000L) * 8 + (sub & 7);
        }
        int base = (int) (minute % 1000000000L) * 2;
        return KIND_REMINDER.equals(kind) ? base + 1 : base;
    }

    /** يجدول محاولات التكرار بعد [prayerTime] (الأذان) إن فُعّلت ولم تُؤكَّد الصلاة. */
    static void scheduleRepeats(Context c, long prayerTime, String title, String body) {
        AdhanSettings s = AdhanSettings.load(c);
        if (!s.repeatEnabled) return;
        AlarmManager am = manager(c);
        if (am == null) return;
        boolean exact = canExact(c);
        long step = (long) s.repeatMinutes * 60000L;
        for (int k = 1; k <= s.repeatCount; k++) {
            long t = prayerTime + step * k;
            if (t <= System.currentTimeMillis()) continue;
            PendingIntent pi = pending(c, idOf(t, KIND_REPEAT, k), KIND_REPEAT,
                    title, body, prayerTime);
            if (exact) {
                try {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi);
                } catch (SecurityException e) {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi);
                }
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi);
            }
        }
    }

    /** يلغي كل محاولات تكرار الصلاة التي وقتها [prayerTime] (عند التأكيد). */
    static void cancelRepeats(Context c, long prayerTime) {
        AdhanSettings s = AdhanSettings.load(c);
        AlarmManager am = manager(c);
        if (am == null) return;
        long step = (long) s.repeatMinutes * 60000L;
        for (int k = 1; k <= s.repeatCount; k++) {
            long t = prayerTime + step * k;
            am.cancel(pending(c, idOf(t, KIND_REPEAT, k), KIND_REPEAT, "", "", prayerTime));
        }
    }

    private static PendingIntent pending(Context c, int id, String kind, String title,
                                         String body, long when) {
        Intent i = new Intent(c, AdhanReceiver.class)
                .setAction(ACTION)
                .putExtra("id", id)
                .putExtra("kind", kind)
                .putExtra("title", title)
                .putExtra("body", body)
                .putExtra("when", when);
        return PendingIntent.getBroadcast(c, id, i,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }
}
