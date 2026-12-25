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

    /** إشعار ملء الشاشة عند الأذان (شاشة القفل). مفعّل افتراضيًا كما كان سابقًا. */
    boolean fsEnabled = true;
    /** تصميم الإشعار: ٠ = الصورة الأصلية، ١–٥ = المشاهد الخمسة (AdhanSceneView). */
    int fsStyle = 0;
    /** تأثيرات ملء الشاشة: اهتزاز مخصص + نغمة قصيرة متناسبة مع التصميم المختار. */
    boolean fsEffects = true;
    /** إظهار دعاء ما بعد الأذان في إشعار عند انتهاء الأذان. مفعّل افتراضيًا. */
    boolean duaAfterAdhan = true;
    /** صوت إشعار ما بعد الأذان: ٠ = صامت، ١ = نغمة نظام. */
    int duaSound = 0;
    /** محتوى إشعار ما بعد الأذان: ٠ = الدعاء فقط، ١ = الدعاء + أذكار، ٢ = أذكار فقط. */
    int duaContent = 0;
    /** تكرار التذكير بالصلاة بعد الأذان إن لم تُؤكَّد. مفعّل افتراضيًا. */
    boolean repeatEnabled = true;
    /** الفاصل بين التكرارات بالدقائق (٥–٦٠). */
    int repeatMinutes = 15;
    /** عدد مرات التكرار (١–٦). */
    int repeatCount = 2;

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
        s.fsEnabled = p.getBoolean("fsEnabled", true);
        s.fsStyle = clampInt(p.getInt("fsStyle", 0), 0, 5);
        s.fsEffects = p.getBoolean("fsEffects", true);
        s.duaAfterAdhan = p.getBoolean("duaAfterAdhan", true);
        s.duaSound = clampInt(p.getInt("duaSound", 0), 0, 1);
        s.duaContent = clampInt(p.getInt("duaContent", 0), 0, 2);
        s.repeatEnabled = p.getBoolean("repeatEnabled", true);
        s.repeatMinutes = clampInt(p.getInt("repeatMinutes", 15), 5, 60);
        s.repeatCount = clampInt(p.getInt("repeatCount", 2), 1, 6);
        return s;
    }

    static void save(Context c, int sound, double volume, boolean alarmStream,
                     boolean vibrate, boolean reminderSound, String voicePath) {
        save(c, sound, volume, alarmStream, vibrate, reminderSound, voicePath, true, 0);
    }

    static void save(Context c, int sound, double volume, boolean alarmStream,
                     boolean vibrate, boolean reminderSound, String voicePath,
                     boolean fsEnabled, int fsStyle) {
        save(c, sound, volume, alarmStream, vibrate, reminderSound, voicePath,
                fsEnabled, fsStyle, true);
    }

    static void save(Context c, int sound, double volume, boolean alarmStream,
                     boolean vibrate, boolean reminderSound, String voicePath,
                     boolean fsEnabled, int fsStyle, boolean duaAfterAdhan) {
        save(c, sound, volume, alarmStream, vibrate, reminderSound, voicePath,
                fsEnabled, fsStyle, duaAfterAdhan, 0, 0, true, 15, 2);
    }

    static void save(Context c, int sound, double volume, boolean alarmStream,
                     boolean vibrate, boolean reminderSound, String voicePath,
                     boolean fsEnabled, int fsStyle, boolean duaAfterAdhan,
                     int duaSound, int duaContent, boolean repeatEnabled,
                     int repeatMinutes, int repeatCount) {
        save(c, sound, volume, alarmStream, vibrate, reminderSound, voicePath,
                fsEnabled, fsStyle, duaAfterAdhan, duaSound, duaContent,
                repeatEnabled, repeatMinutes, repeatCount, true);
    }

    static void save(Context c, int sound, double volume, boolean alarmStream,
                     boolean vibrate, boolean reminderSound, String voicePath,
                     boolean fsEnabled, int fsStyle, boolean duaAfterAdhan,
                     int duaSound, int duaContent, boolean repeatEnabled,
                     int repeatMinutes, int repeatCount, boolean fsEffects) {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putInt("sound", clampInt(sound, SOUND_FULL, SOUND_TWO_TAKBIRS))
                .putFloat("volume", (float) Math.max(0.05, Math.min(1.0, volume)))
                .putBoolean("alarmStream", alarmStream)
                .putBoolean("vibrate", vibrate)
                .putBoolean("reminderSound", reminderSound)
                .putString("voicePath", voicePath == null ? "" : voicePath)
                .putBoolean("fsEnabled", fsEnabled)
                .putInt("fsStyle", clampInt(fsStyle, 0, 5))
                .putBoolean("fsEffects", fsEffects)
                .putBoolean("duaAfterAdhan", duaAfterAdhan)
                .putInt("duaSound", clampInt(duaSound, 0, 1))
                .putInt("duaContent", clampInt(duaContent, 0, 2))
                .putBoolean("repeatEnabled", repeatEnabled)
                .putInt("repeatMinutes", clampInt(repeatMinutes, 5, 60))
                .putInt("repeatCount", clampInt(repeatCount, 1, 6))
                .apply();
    }

    private static int clampInt(int v, int lo, int hi) {
        return Math.max(lo, Math.min(hi, v));
    }
}
