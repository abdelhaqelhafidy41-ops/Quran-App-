package com.abdelhaq.quran.alkarim;

import android.content.Context;
import android.content.SharedPreferences;

import java.io.File;

/**
 * إعدادات الأذان كما يقرؤها الجانب الأصلي وقت التنبيه (والتطبيق قد يكون مغلقًا).
 * تُرسَل من Dart عبر AdhanBridge.saveSettings وتُحفظ هنا.
 */
final class AdhanSettings {
    static final int SOUND_FULL = 0;   // الأذان كاملًا
    static final int SOUND_TONE = 1;   // نغمة إشعار قصيرة
    static final int SOUND_SILENT = 2; // إشعار بلا صوت
    static final int SOUND_TWO_TAKBIRS = 3; // التكبيرتان فقط

    private static final String PREFS = "adhan_settings";

    int sound = SOUND_FULL;
    /** شدة صوت الأذان من 0 إلى 1 (نسبةً لمستوى المجرى في الهاتف). */
    float volume = 1f;
    /** true: مجرى المنبّه (يُسمع حتى في الوضع الصامت)، false: مجرى الإشعارات. */
    boolean alarmStream = true;
    boolean vibrate = true;
    /** صوت التذكير قبل الأذان. */
    boolean reminderSound = true;
    /** مسار ملف الأذان المفضّل المحمَّل؛ فارغ = الأذان المضمّن في res/raw. */
    String voicePath = "";

    private AdhanSettings() {
    }

    /** هل الملف المفضّل المحمَّل موجود فعلًا؟ */
    boolean hasVoiceFile() {
        if (voicePath == null || voicePath.isEmpty()) return false;
        File f = new File(voicePath);
        return f.isFile() && f.length() > 0;
    }

    static AdhanSettings load(Context c) {
        SharedPreferences p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        AdhanSettings s = new AdhanSettings();
        s.sound = clampInt(p.getInt("sound", SOUND_FULL), SOUND_FULL, SOUND_TWO_TAKBIRS);
        s.volume = Math.max(0.05f, Math.min(1f, p.getFloat("volume", 1f)));
        s.alarmStream = p.getBoolean("alarmStream", true);
        s.vibrate = p.getBoolean("vibrate", true);
        s.reminderSound = p.getBoolean("reminderSound", true);
        s.voicePath = p.getString("voicePath", "");
        return s;
    }

    static void save(Context c, int sound, double volume, boolean alarmStream,
                     boolean vibrate, boolean reminderSound, String voicePath) {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putInt("sound", clampInt(sound, SOUND_FULL, SOUND_TWO_TAKBIRS))
                .putFloat("volume", (float) Math.max(0.05, Math.min(1.0, volume)))
                .putBoolean("alarmStream", alarmStream)
                .putBoolean("vibrate", vibrate)
                .putBoolean("reminderSound", reminderSound)
                .putString("voicePath", voicePath == null ? "" : voicePath)
                .apply();
    }

    private static int clampInt(int v, int lo, int hi) {
        return Math.max(lo, Math.min(hi, v));
    }
}
