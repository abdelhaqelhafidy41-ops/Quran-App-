package com.abdelhaq.quran.alkarim;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.graphics.drawable.Icon;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.VibrationEffect;
import android.os.Vibrator;

/**
 * قنوات وإشعارات الأذان والتذكير. كل أنواع الصوت تحتاج قنوات مختلفة لأن قناة
 * الإشعارات لا يتغيّر صوتها بعد إنشائها. الاهتزاز يُدار يدويًا ليحترم إعداد المستخدم.
 */
final class AdhanNotifications {
    /** إشعار أثناء تشغيل الأذان (صامت؛ الصوت من MediaPlayer) مع زر الإيقاف. */
    static final String CH_PLAYBACK = "adhan_playback";
    /** إشعار وقت الصلاة بنغمة النظام. */
    static final String CH_TONE = "adhan_tone";
    /** إشعار وقت الصلاة بلا صوت. */
    static final String CH_SILENT = "adhan_silent";
    /** التذكير قبل الأذان بنغمة. */
    static final String CH_REMINDER = "adhan_reminder";
    /** التذكير قبل الأذان بلا صوت. */
    static final String CH_REMINDER_QUIET = "adhan_reminder_quiet";
    /** احتياطي: صوت الأذان عبر القناة إن تعذّر تشغيل الخدمة الأمامية. */
    static final String CH_FALLBACK = "adhan_alerts_custom";
    /** التذكيرات العامة (الورد اليومي، الكهف، الصيام): هادئة بنغمة النظام. */
    static final String CH_NOTE = "daily_notes";

    private static final String CH_LEGACY = "adhan_alerts";
    private static final int ACCENT = 0xFF1B6B50;
    private static final int REQ_STOP = 4102;
    private static final int REQ_LOCK_SCREEN = 4103;
    private static final long[] VIBRATION = {0, 500, 250, 500};

    private AdhanNotifications() {
    }

    private static NotificationManager nm(Context c) {
        return (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
    }

    // ------------------------------------------------------------------ القنوات

    static void ensureChannels(Context c) {
        NotificationManager nm = nm(c);
        if (nm == null) return;
        Uri tone = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
        AudioAttributes attrs = new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build();

        if (nm.getNotificationChannel(CH_LEGACY) != null) {
            nm.deleteNotificationChannel(CH_LEGACY);
        }
        if (nm.getNotificationChannel(CH_PLAYBACK) == null) {
            NotificationChannel ch = new NotificationChannel(
                    CH_PLAYBACK, "تشغيل الأذان", NotificationManager.IMPORTANCE_HIGH);
            ch.setDescription("يظهر أثناء تشغيل صوت الأذان ومعه زر الإيقاف");
            ch.setSound(null, null);
            ch.enableVibration(false);
            nm.createNotificationChannel(ch);
        }
        if (nm.getNotificationChannel(CH_TONE) == null) {
            NotificationChannel ch = new NotificationChannel(
                    CH_TONE, "تنبيه الصلاة (نغمة)", NotificationManager.IMPORTANCE_HIGH);
            ch.setDescription("إشعار عند دخول وقت الصلاة بنغمة قصيرة");
            ch.setSound(tone, attrs);
            ch.enableVibration(false);
            nm.createNotificationChannel(ch);
        }
        if (nm.getNotificationChannel(CH_SILENT) == null) {
            NotificationChannel ch = new NotificationChannel(
                    CH_SILENT, "تنبيه الصلاة (صامت)", NotificationManager.IMPORTANCE_HIGH);
            ch.setDescription("إشعار عند دخول وقت الصلاة بلا صوت");
            ch.setSound(null, null);
            ch.enableVibration(false);
            nm.createNotificationChannel(ch);
        }
        if (nm.getNotificationChannel(CH_REMINDER) == null) {
            NotificationChannel ch = new NotificationChannel(
                    CH_REMINDER, "التذكير قبل الأذان", NotificationManager.IMPORTANCE_HIGH);
            ch.setDescription("تذكير قبل دخول وقت الصلاة بدقائق");
            ch.setSound(tone, attrs);
            ch.enableVibration(false);
            nm.createNotificationChannel(ch);
        }
        if (nm.getNotificationChannel(CH_NOTE) == null) {
            NotificationChannel ch = new NotificationChannel(
                    CH_NOTE, "التذكيرات اليومية", NotificationManager.IMPORTANCE_DEFAULT);
            ch.setDescription("تذكير بالورد اليومي وسورة الكهف وصيام النوافل");
            ch.setSound(tone, attrs);
            ch.enableVibration(false);
            nm.createNotificationChannel(ch);
        }
        if (nm.getNotificationChannel(CH_REMINDER_QUIET) == null) {
            NotificationChannel ch = new NotificationChannel(
                    CH_REMINDER_QUIET, "التذكير قبل الأذان (صامت)",
                    NotificationManager.IMPORTANCE_DEFAULT);
            ch.setDescription("تذكير قبل دخول وقت الصلاة بلا صوت");
            ch.setSound(null, null);
            ch.enableVibration(false);
            nm.createNotificationChannel(ch);
        }
    }

    private static void ensureFallbackChannel(Context c) {
        NotificationManager nm = nm(c);
        if (nm == null || nm.getNotificationChannel(CH_FALLBACK) != null) return;
        NotificationChannel ch = new NotificationChannel(
                CH_FALLBACK, "تنبيه الأذان", NotificationManager.IMPORTANCE_HIGH);
        ch.setDescription("تنبيه عند دخول وقت الصلاة");
        ch.enableVibration(true);
        ch.setVibrationPattern(VIBRATION);
        int res = AdhanReceiver.customSoundId(c);
        Uri sound = res != 0
                ? Uri.parse("android.resource://" + c.getPackageName() + "/" + res)
                : RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
        ch.setSound(sound, new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build());
        nm.createNotificationChannel(ch);
    }

    // ------------------------------------------------------------------ البناء

    private static PendingIntent openApp(Context c) {
        Intent launch = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (launch == null) return null;
        return PendingIntent.getActivity(c, 0, launch,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }

    private static PendingIntent lockScreen(Context c) {
        Intent intent = new Intent(c, AdhanLockScreenActivity.class)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK
                        | Intent.FLAG_ACTIVITY_CLEAR_TOP
                        | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        return PendingIntent.getActivity(c, REQ_LOCK_SCREEN, intent,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }

    /** أساس مشترك: لون التطبيق، عنوان، سطر موجز، ونص موسّع (BigText). */
    private static Notification.Builder base(Context c, String channel, String title,
                                             String body, long when) {
        ensureChannels(c);
        String text = body == null ? "" : body;
        int nl = text.indexOf('\n');
        String first = nl >= 0 ? text.substring(0, nl) : text;
        Notification.Builder b = new Notification.Builder(c, channel)
                .setSmallIcon(R.drawable.ic_stat_quran)
                .setColor(ACCENT)
                .setContentTitle(title)
                .setContentText(first)
                .setStyle(new Notification.BigTextStyle().bigText(text))
                .setWhen(when)
                .setShowWhen(true)
                .setVisibility(Notification.VISIBILITY_PUBLIC);
        PendingIntent open = openApp(c);
        if (open != null) b.setContentIntent(open);
        return b;
    }

    private static Notification.Action stopAction(Context c) {
        Intent i = new Intent(c, AdhanReceiver.class).setAction(AdhanReceiver.ACTION_STOP);
        PendingIntent pi = PendingIntent.getBroadcast(c, REQ_STOP, i,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        return new Notification.Action.Builder(
                Icon.createWithResource(c, android.R.drawable.ic_media_pause),
                "إيقاف الأذان", pi).build();
    }

    /** إشعار الخدمة الأمامية أثناء تشغيل الأذان (مستمر + زر إيقاف). */
    static Notification playing(Context c, String title, String body, long when) {
        Notification.Builder b = base(c, CH_PLAYBACK, title, body, when)
                .setFullScreenIntent(lockScreen(c), true)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setCategory(Notification.CATEGORY_ALARM)
                .addAction(stopAction(c));
        if (Build.VERSION.SDK_INT >= 31) {
            b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE);
        }
        return b.build();
    }

    /** إشعار وقت الصلاة العادي (بعد انتهاء الأذان، أو في وضع النغمة/الصامت). */
    static Notification prayerAlert(Context c, String channel, String title, String body,
                                    long when, boolean onlyAlertOnce) {
        return base(c, channel, title, body, when)
                .setAutoCancel(true)
                .setOnlyAlertOnce(onlyAlertOnce)
                .setCategory(Notification.CATEGORY_ALARM)
                .build();
    }

    /** احتياطي: صوت الأذان يأتي من القناة نفسها. */
    static Notification fallback(Context c, String title, String body, long when) {
        ensureFallbackChannel(c);
        return base(c, CH_FALLBACK, title, body, when)
                .setAutoCancel(true)
                .setCategory(Notification.CATEGORY_ALARM)
                .build();
    }

    /**
     * التذكير قبل الأذان: يعرض عدّادًا تنازليًا حيًّا حتى وقت الصلاة ويختفي تلقائيًا
     * عند دخول الوقت.
     */
    static Notification reminder(Context c, boolean quiet, String title, String body,
                                 long prayerTime) {
        long left = Math.max(60000L, prayerTime - System.currentTimeMillis());
        return base(c, quiet ? CH_REMINDER_QUIET : CH_REMINDER, title, body, prayerTime)
                .setCategory(Notification.CATEGORY_REMINDER)
                .setAutoCancel(true)
                .setTimeoutAfter(left)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
                .build();
    }

    /** تذكير عام (ورد، كهف، صيام): إشعار عادي يُزال بالضغط. */
    static Notification note(Context c, String title, String body, long when) {
        return base(c, CH_NOTE, title, body, when)
                .setAutoCancel(true)
                .setCategory(Notification.CATEGORY_REMINDER)
                .build();
    }

    static void notify(Context c, int id, Notification n) {
        NotificationManager nm = nm(c);
        if (nm == null) return;
        try {
            nm.notify(id, n);
        } catch (Exception ignored) {
        }
    }

    // ------------------------------------------------------------------ الاهتزاز

    static void vibrate(Context c) {
        try {
            Vibrator v = (Vibrator) c.getSystemService(Context.VIBRATOR_SERVICE);
            if (v != null && v.hasVibrator()) {
                v.vibrate(VibrationEffect.createWaveform(VIBRATION, -1));
            }
        } catch (Exception ignored) {
        }
    }

    static void cancelVibration(Context c) {
        try {
            Vibrator v = (Vibrator) c.getSystemService(Context.VIBRATOR_SERVICE);
            if (v != null) v.cancel();
        } catch (Exception ignored) {
        }
    }
}
