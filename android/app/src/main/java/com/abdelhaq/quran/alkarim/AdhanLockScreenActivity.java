package com.abdelhaq.quran.alkarim;

import android.app.Activity;
import android.app.KeyguardManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.media.AudioAttributes;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.view.View;
import android.view.WindowManager;
import android.widget.ImageView;

/** شاشة صورة المسجد التي يعرضها إشعار الأذان فقط أثناء قفل الهاتف. */
public class AdhanLockScreenActivity extends Activity {
    static final String ACTION_CLOSE = "com.abdelhaq.quran.alkarim.ADHAN_LOCK_SCREEN_CLOSE";

    private boolean receiverRegistered;
    private Vibrator vibrator;
    private Ringtone ringtone;

    private final BroadcastReceiver closeReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            finish();
        }
    };

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true);
            setTurnScreenOn(true);
        }
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
                | WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
                | WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);

        IntentFilter filter = new IntentFilter(ACTION_CLOSE);
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(closeReceiver, filter, Context.RECEIVER_NOT_EXPORTED);
        } else {
            registerReceiver(closeReceiver, filter);
        }
        receiverRegistered = true;

        boolean testMode = getIntent().getBooleanExtra("test", false);
        KeyguardManager keyguard = (KeyguardManager) getSystemService(Context.KEYGUARD_SERVICE);
        if (!testMode && (keyguard == null || !keyguard.isKeyguardLocked()
                || !AdhanPlayerService.isAdhanActive())) {
            finish();
            return;
        }

        getWindow().getDecorView().setSystemUiVisibility(
                View.SYSTEM_UI_FLAG_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                        | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);

        AdhanSettings s = AdhanSettings.load(this);
        if (s.fsEffects) playSceneEffects(s.fsStyle);
        if (s.fsStyle >= 1 && s.fsStyle <= 5) {
            View scene = AdhanSceneView.create(this, s.fsStyle,
                    getIntent().getStringExtra("title"),
                    getIntent().getStringExtra("body"));
            scene.setOnClickListener(view -> finish());
            setContentView(scene);
        } else {
            // التصميم الأصلي (الصورة) يبقى كما هو عند اختيار ٠.
            ImageView mosque = new ImageView(this);
            mosque.setImageResource(R.drawable.adhan_mosque);
            mosque.setScaleType(ImageView.ScaleType.CENTER_CROP);
            mosque.setBackgroundColor(0xFF07182B);
            mosque.setContentDescription("انقر لإغلاق صورة المسجد");
            mosque.setOnClickListener(view -> finish());
            setContentView(mosque);
        }
    }

    /** اهتزاز مخصص لكل تصميم + نغمة قصيرة متناسبة (توقف عند إغلاق الشاشة). */
    private void playSceneEffects(int style) {
        try {
            vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (vibrator != null && vibrator.hasVibrator()) {
                long[] pattern;
                switch (style) {
                    case 1: pattern = new long[]{0, 220, 140, 220, 140, 380}; break; // غروب: نبضتان طويلتان
                    case 2: pattern = new long[]{0, 90, 70, 90, 70, 90, 70, 260}; break; // مكة: ومضات سريعة
                    case 3: pattern = new long[]{0, 450, 220, 450}; break; // فجر: موجتان هادئتان
                    case 4: pattern = new long[]{0, 160, 120, 160, 120, 160, 320}; break; // هلال: ثلاث نبضات صاعدة
                    case 5: pattern = new long[]{0, 120, 90, 120, 90, 120}; break; // نهار: نبضات خفيفة قصيرة
                    default: pattern = new long[]{0, 300, 160, 300}; break; // الأصلي
                }
                vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1));
            }
        } catch (Exception ignored) {
        }
        try {
            int uriType = style == 3 ? RingtoneManager.TYPE_ALARM : RingtoneManager.TYPE_NOTIFICATION;
            Uri uri = RingtoneManager.getDefaultUri(uriType);
            ringtone = RingtoneManager.getRingtone(this, uri);
            if (ringtone != null) {
                if (Build.VERSION.SDK_INT >= 28) {
                    ringtone.setAudioAttributes(new AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build());
                }
                ringtone.play();
            }
        } catch (Exception ignored) {
        }
    }

    private void stopSceneEffects() {
        try {
            if (vibrator != null) vibrator.cancel();
        } catch (Exception ignored) {
        }
        try {
            if (ringtone != null && ringtone.isPlaying()) ringtone.stop();
        } catch (Exception ignored) {
        }
        vibrator = null;
        ringtone = null;
    }

    @Override
    protected void onDestroy() {
        stopSceneEffects();
        if (receiverRegistered) {
            try {
                unregisterReceiver(closeReceiver);
            } catch (Exception ignored) {
            }
            receiverRegistered = false;
        }
        super.onDestroy();
    }
}
