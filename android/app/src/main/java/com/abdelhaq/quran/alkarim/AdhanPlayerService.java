package com.abdelhaq.quran.alkarim;

import android.app.Notification;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.content.res.AssetFileDescriptor;
import android.media.AudioAttributes;
import android.media.AudioFocusRequest;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.PowerManager;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;

/**
 * خدمة أمامية تشغّل صوت الأذان (res/raw/adhan) وقت الصلاة، فيُسمع كاملًا حتى والتطبيق
 * مغلق. تعرض إشعارًا مع زر «إيقاف الأذان»، وتتوقف تلقائيًا عند انتهاء الصوت أو عند
 * فقدان تركيز الصوت (مكالمة مثلًا). مجرى الصوت وشدّته من {@link AdhanSettings}.
 */
public class AdhanPlayerService extends Service {
    static final String ACTION_PLAY = "com.abdelhaq.quran.alkarim.ADHAN_PLAY";

    /** حدّ أمان: لا يستمر التشغيل أكثر من هذا مهما كان طول الملف. */
    private static final long MAX_PLAY_MS = 8 * 60 * 1000L;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable safetyStop = new Runnable() {
        @Override
        public void run() {
            finish();
        }
    };

    private MediaPlayer player;
    private PowerManager.WakeLock wakeLock;
    private AudioManager audio;
    private AudioFocusRequest focusRequest;
    private boolean finished;
    private static volatile boolean adhanActive;

    static boolean isAdhanActive() {
        return adhanActive;
    }

    private int notifId = 1;
    private String title;
    private String body;
    private long when;

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null || !ACTION_PLAY.equals(intent.getAction())) {
            stopSelf();
            return START_NOT_STICKY;
        }
        finished = false;
        adhanActive = true;
        notifId = Math.max(1, intent.getIntExtra("id", 1));
        title = intent.getStringExtra("title");
        body = intent.getStringExtra("body");
        when = intent.getLongExtra("when", System.currentTimeMillis());
        if (title == null) title = "حان موعد الصلاة";
        if (body == null) body = "";

        // يجب استدعاء startForeground فورًا بعد startForegroundService.
        try {
            Notification n = AdhanNotifications.playing(this, title, body, when);
            if (Build.VERSION.SDK_INT >= 29) {
                startForeground(notifId, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK);
            } else {
                startForeground(notifId, n);
            }
        } catch (Exception e) {
            adhanActive = false;
            // لا نستطيع العمل كخدمة أمامية: لا نستبدل التكبيرتين بالأذان الكامل.
            if (AdhanSettings.load(this).sound == AdhanSettings.SOUND_TWO_TAKBIRS) {
                AdhanNotifications.notify(this, notifId, AdhanNotifications.prayerAlert(this,
                        AdhanNotifications.CH_TONE, title, body, when, false));
            } else {
                AdhanNotifications.notify(this, notifId,
                        AdhanNotifications.fallback(this, title, body, when));
            }
            stopSelf();
            return START_NOT_STICKY;
        }

        releaseResources();
        begin();
        return START_NOT_STICKY;
    }

    private void begin() {
        AdhanSettings s = AdhanSettings.load(this);
        int res = AdhanReceiver.customSoundId(this);
        boolean useFile = s.hasVoiceFile();
        boolean twoTakbirs = s.sound == AdhanSettings.SOUND_TWO_TAKBIRS;
        // ملف التكبيرتين مضمّن ضمن Flutter assets باسم assets/takbir.mp3.
        if (!twoTakbirs && res == 0 && !useFile) {
            finish();
            return;
        }

        PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
        if (pm != null) {
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "alkarim:adhan");
            wakeLock.acquire(MAX_PLAY_MS + 60000L);
        }

        AudioAttributes attrs = new AudioAttributes.Builder()
                .setUsage(s.alarmStream
                        ? AudioAttributes.USAGE_ALARM
                        : AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build();

        audio = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
        if (audio != null) {
            focusRequest = new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(attrs)
                    .setOnAudioFocusChangeListener(new AudioManager.OnAudioFocusChangeListener() {
                        @Override
                        public void onAudioFocusChange(int change) {
                            if (change == AudioManager.AUDIOFOCUS_LOSS
                                    || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
                                finish();
                            }
                        }
                    })
                    .build();
            // التركيز مجاملة لبقية التطبيقات: نكمل التشغيل حتى لو لم يُمنح.
            audio.requestAudioFocus(focusRequest);
        }

        try {
            player = new MediaPlayer();
            player.setAudioAttributes(attrs);
            if (twoTakbirs) {
                File audioFile = copyTwoTakbirsAsset();
                if (audioFile == null || !audioFile.isFile()) {
                    finish();
                    return;
                }
                player.setDataSource(audioFile.getAbsolutePath());
            } else if (useFile) {
                player.setDataSource(s.voicePath);
            } else {
                AssetFileDescriptor afd = getResources().openRawResourceFd(res);
                try {
                    player.setDataSource(afd.getFileDescriptor(), afd.getStartOffset(),
                            afd.getLength());
                } finally {
                    afd.close();
                }
            }
            player.setVolume(s.volume, s.volume);
            player.setOnPreparedListener(new MediaPlayer.OnPreparedListener() {
                @Override
                public void onPrepared(MediaPlayer mp) {
                    mp.start();
                }
            });
            player.setOnCompletionListener(new MediaPlayer.OnCompletionListener() {
                @Override
                public void onCompletion(MediaPlayer mp) {
                    finish(true);
                }
            });
            player.setOnErrorListener(new MediaPlayer.OnErrorListener() {
                @Override
                public boolean onError(MediaPlayer mp, int what, int extra) {
                    finish();
                    return true;
                }
            });
            player.prepareAsync();
        } catch (Exception e) {
            finish();
            return;
        }

        if (s.vibrate) AdhanNotifications.vibrate(this);
        handler.postDelayed(safetyStop, MAX_PLAY_MS);
    }

    /** ينسخ ملف التكبيرتين المضمّن في Flutter assets إلى ملف مؤقت للتشغيل. */
    private File copyTwoTakbirsAsset() throws Exception {
        File output = new File(getCacheDir(), "two-takbirs.mp3");
        byte[] buffer = new byte[8192];
        long totalBytes = 0;
        try (InputStream in = getAssets().open("flutter_assets/assets/takbir.mp3");
             FileOutputStream out = new FileOutputStream(output, false)) {
            int count;
            while ((count = in.read(buffer)) != -1) {
                out.write(buffer, 0, count);
                totalBytes += count;
            }
            out.flush();
        }
        if (totalBytes == 0) {
            output.delete();
            return null;
        }
        return output;
    }

    private void releaseResources() {
        handler.removeCallbacks(safetyStop);
        if (player != null) {
            try {
                player.setOnCompletionListener(null);
                player.setOnErrorListener(null);
                player.release();
            } catch (Exception ignored) {
            }
            player = null;
        }
        if (audio != null && focusRequest != null) {
            try {
                audio.abandonAudioFocusRequest(focusRequest);
            } catch (Exception ignored) {
            }
            focusRequest = null;
        }
        if (wakeLock != null) {
            try {
                if (wakeLock.isHeld()) wakeLock.release();
            } catch (Exception ignored) {
            }
            wakeLock = null;
        }
        AdhanNotifications.cancelVibration(this);
    }

    /** نص إشعار ما بعد الأذان حسب المحتوى المختار: ٠ دعاء، ١ دعاء+أذكار، ٢ أذكار فقط. */
    private static String duaContentText(int content) {
        String dua = "اللهم رب هذه الدعوة التامة والصلاة القائمة آتِ محمدًا الوسيلة والفضيلة "
                + "وابعثه مقامًا محمودًا الذي وعدته، إنك لا تخلف الميعاد.\nتقبل الله صلاتك.";
        String adhkar = "أذكار بعد الصلاة:\n"
                + "• أستغفر الله (٣ مرات)\n"
                + "• اللهم أنت السلام ومنك السلام تباركت يا ذا الجلال والإكرام\n"
                + "• سبحان الله (٣٣) • الحمد لله (٣٣) • الله أكبر (٣٣)\n"
                + "• لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير";
        if (content == 1) return dua + "\n\n" + adhkar;
        if (content == 2) return adhkar;
        return dua;
    }

    /** ينهي التشغيل ويُبقي إشعارًا عاديًا قابلًا للإزالة بعد زوال زر الإيقاف. */
    private void finish() {
        finish(false);
    }

    /** [naturalEnd]: انتهى الأذان طبيعيًا (لا إيقاف يدوي) فيظهر دعاء ما بعده إن فُعّل. */
    private void finish(boolean naturalEnd) {
        if (finished) return;
        finished = true;
        adhanActive = false;
        sendBroadcast(new Intent(AdhanLockScreenActivity.ACTION_CLOSE)
                .setPackage(getPackageName()));
        releaseResources();
        try {
            stopForeground(Service.STOP_FOREGROUND_DETACH);
        } catch (Exception ignored) {
        }
        if (title != null) {
            AdhanNotifications.notify(this, notifId,
                    AdhanNotifications.prayerAlert(this, AdhanNotifications.CH_PLAYBACK,
                            title, body, when, true));
        }
        AdhanSettings ds = AdhanSettings.load(this);
        if (naturalEnd && ds.duaAfterAdhan) {
            AdhanNotifications.notify(this, notifId + 500000,
                    AdhanNotifications.dua(this,
                            ds.duaContent == 2 ? "أذكار بعد الأذان" : "دعاء بعد الأذان",
                            duaContentText(ds.duaContent),
                            System.currentTimeMillis(), ds.duaSound == 1));
        }
        stopSelf();
    }

    @Override
    public void onDestroy() {
        // يصل إلى هنا أيضًا عند الضغط على «إيقاف الأذان» (stopService).
        finish();
        super.onDestroy();
    }
}
