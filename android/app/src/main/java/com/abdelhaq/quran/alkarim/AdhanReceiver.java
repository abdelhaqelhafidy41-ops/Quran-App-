package com.abdelhaq.quran.alkarim;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/**
 * يستقبل منبّهات الأذان والتذكير:
 * <ul>
 *   <li>kind=adhan: يشغّل الأذان كاملًا عبر {@link AdhanPlayerService} (أو نغمة/صامت
 *   حسب الإعدادات)، وعند تعذّر الخدمة يرجع لصوت قناة الإشعار.</li>
 *   <li>kind=reminder: إشعار تذكير قبل الأذان بعدّاد تنازلي.</li>
 *   <li>ACTION_STOP: زر «إيقاف الأذان» في الإشعار.</li>
 * </ul>
 * ملف الصوت المخصّص هو res/raw/adhan.mp3.
 */
public class AdhanReceiver extends BroadcastReceiver {
    static final String ACTION_STOP = "com.abdelhaq.quran.alkarim.ADHAN_STOP";
    static final String ACTION_CONFIRM = "com.abdelhaq.quran.alkarim.ADHAN_CONFIRM_PRAYER";

    @Override
    public void onReceive(Context context, Intent intent) {
        if (ACTION_STOP.equals(intent.getAction())) {
            stopPlayback(context);
            return;
        }
        if (ACTION_CONFIRM.equals(intent.getAction())) {
            long prayerTime = intent.getLongExtra("when", 0L);
            int nid = intent.getIntExtra("id", 0);
            if (prayerTime > 0) AdhanScheduler.cancelRepeats(context, prayerTime);
            if (nid != 0) {
                android.app.NotificationManager nm = (android.app.NotificationManager)
                        context.getSystemService(Context.NOTIFICATION_SERVICE);
                if (nm != null) nm.cancel(nid);
            }
            return;
        }
        String title = intent.getStringExtra("title");
        String body = intent.getStringExtra("body");
        int id = intent.getIntExtra("id", 1);
        long when = intent.getLongExtra("when", System.currentTimeMillis());
        title = title == null ? "حان موعد الصلاة" : title;
        body = body == null ? "" : body;

        if ("repeat".equals(intent.getStringExtra("kind"))) {
            showRepeat(context, id, title, body, when);
        } else if ("reminder".equals(intent.getStringExtra("kind"))) {
            showReminder(context, id, title, body, when);
        } else if ("note".equals(intent.getStringExtra("kind"))) {
            showNote(context, id, title, body, when);
        } else {
            fire(context, id, title, body, when);
        }
    }

    static int customSoundId(Context c) {
        return c.getResources().getIdentifier("adhan", "raw", c.getPackageName());
    }

    static boolean hasCustomSound(Context c) {
        return customSoundId(c) != 0;
    }

    static void stopPlayback(Context c) {
        c.stopService(new Intent(c, AdhanPlayerService.class));
    }

    /** وقت الصلاة: يشغّل الأذان أو يعرض الإشعار حسب الإعدادات. */
    static void fire(Context c, int id, String title, String body, long when) {
        AdhanSettings s = AdhanSettings.load(c);
        scheduleRepeatsAfterAdhan(c, title, body, when);

        boolean playFull = s.sound == AdhanSettings.SOUND_FULL
                && (hasCustomSound(c) || s.hasVoiceFile());
        boolean playTwoTakbirs = s.sound == AdhanSettings.SOUND_TWO_TAKBIRS;
        if (playFull || playTwoTakbirs) {
            try {
                Intent play = new Intent(c, AdhanPlayerService.class)
                        .setAction(AdhanPlayerService.ACTION_PLAY)
                        .putExtra("id", id)
                        .putExtra("title", title)
                        .putExtra("body", body)
                        .putExtra("when", when);
                c.startForegroundService(play);
                return;
            } catch (Exception e) {
                // عند تعذر الخدمة: لا نشغّل ملف الأذان الكامل بدل التكبيرتين.
                if (playTwoTakbirs) {
                    AdhanNotifications.notify(c, id, AdhanNotifications.prayerAlert(c,
                            AdhanNotifications.CH_TONE, title, body, when, false));
                } else {
                    AdhanNotifications.notify(c, id,
                            AdhanNotifications.fallback(c, title, body, when));
                }
                return;
            }
        }

        boolean silent = s.sound == AdhanSettings.SOUND_SILENT;
        AdhanNotifications.notify(c, id, AdhanNotifications.prayerAlert(c,
                silent ? AdhanNotifications.CH_SILENT : AdhanNotifications.CH_TONE,
                title, body, when, false));
        if (s.vibrate) AdhanNotifications.vibrate(c);
    }

    /** التذكير قبل الأذان؛ [prayerTime] لحظة الصلاة التي يعدّ العدّاد حتى حلولها. */
    static void showReminder(Context c, int id, String title, String body, long prayerTime) {
        AdhanSettings s = AdhanSettings.load(c);
        AdhanNotifications.notify(c, id,
                AdhanNotifications.reminder(c, !s.reminderSound, title, body, prayerTime));
    }

    /** تكرار تذكير بالصلاة بعد الأذان (مع زر التأكيد) إن لم تُؤكَّد بعد. */
    static void showRepeat(Context c, int id, String title, String body, long prayerTime) {
        AdhanSettings s = AdhanSettings.load(c);
        if (!s.repeatEnabled) return;
        String text = body == null ? "" : body;
        if (!text.contains("صلّيت")) {
            text = (text.isEmpty() ? "" : text + "\n")
                    + "إن لم تكن قد صلّيت بعد، فهذا تذكير لطيف. اضغط «صلّيت» عند أدائها لإيقاف التكرار.";
        }
        AdhanNotifications.notify(c, id,
                AdhanNotifications.repeat(c, !s.reminderSound, title, text, prayerTime, id));
        if (s.vibrate) AdhanNotifications.vibrate(c);
    }

    /** عند الأذان: جدول محاولات التكرار لاحقًا إن فُعّلت (تُلغى عند التأكيد). */
    static void scheduleRepeatsAfterAdhan(Context c, String title, String body, long prayerTime) {
        AdhanSettings s = AdhanSettings.load(c);
        if (!s.repeatEnabled) return;
        AdhanScheduler.scheduleRepeats(c, prayerTime, title, body);
    }

    /** تذكير عام (الورد، الكهف، الصيام): إشعار هادئ بنغمة النظام دون أذان. */
    static void showNote(Context c, int id, String title, String body, long when) {
        AdhanNotifications.notify(c, id, AdhanNotifications.note(c, title, body, when));
    }
}
