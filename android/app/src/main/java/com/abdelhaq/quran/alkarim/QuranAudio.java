package com.abdelhaq.quran.alkarim;

import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.media.PlaybackParams;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;

import java.lang.ref.WeakReference;
import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * مشغّل التلاوة: يغلّف MediaPlayer ويكشفه لـ Dart عبر قناتين:
 * - "quran/audio" (أوامر): play(source,title,subtitle,rate) / pause / resume / seek(ms) / stop / setRate(rate)
 * - "quran/audio_events" (أحداث): {state, position, duration}
 *   الحالات: buffering | playing | paused | completed | stopped | error | command
 *   (command: ضغط المستخدم "التالية/السابقة" من الإشعار؛ المفتاح command = next | previous)
 * source: رابط https أو مسار ملف محلي.
 * الإشعار والخدمة الأمامية في {@link PlaybackService}.
 */
public class QuranAudio {
    private static final int REQ_NOTIFICATIONS = 7392;
    private static QuranAudio instance;

    private final Context context;
    private WeakReference<Activity> activityReference;
    private final Handler handler = new Handler(Looper.getMainLooper());

    private MediaPlayer player;
    private boolean prepared = false;
    private boolean playing = false;
    private float speed = 1f;
    private String title = "القرآن الكريم";
    private String subtitle = "";
    private boolean askedNotifications = false;
    private EventChannel.EventSink sink;

    private final Runnable ticker = new Runnable() {
        @Override
        public void run() {
            if (player != null && prepared && playing) {
                emit("playing", null);
                handler.postDelayed(this, 250);
            }
        }
    };

    public QuranAudio(Context context) {
        this.context = context.getApplicationContext();
        updateActivity(context);
        instance = this;
    }

    static synchronized QuranAudio getOrCreate(Context context) {
        if (instance == null) return new QuranAudio(context);
        instance.updateActivity(context);
        return instance;
    }

    private void updateActivity(Context context) {
        Activity activity = context instanceof Activity ? (Activity) context : null;
        activityReference = new WeakReference<>(activity);
    }

    /** يفصل أحداث Flutter عند إغلاق الواجهة مع إبقاء MediaPlayer والخدمة الأمامية. */
    void detach() {
        sink = null;
        handler.removeCallbacks(ticker);
    }

    /** أوامر الإشعار والسماعات (تأتي من PlaybackService). */
    static void handleCommand(final String cmd) {
        final QuranAudio a = instance;
        if (a == null) return;
        a.handler.post(new Runnable() {
            @Override
            public void run() {
                a.runCommand(cmd);
            }
        });
    }

    /** استدعاء عند سحب شريط التقدم في إشعار الوسائط أو شاشة القفل. */
    static void handleSeekTo(final long positionMs) {
        final QuranAudio a = instance;
        if (a == null) return;
        a.handler.post(new Runnable() {
            @Override
            public void run() {
                if (a.player == null || !a.prepared) return;
                long duration = a.player.getDuration();
                long bounded = Math.max(0L, Math.min(positionMs, duration));
                a.player.seekTo((int) bounded);
                a.emit(a.playing ? "playing" : "paused", null);
                a.updateService(a.playing);
            }
        });
    }

    private void runCommand(String cmd) {
        switch (cmd) {
            case "toggle":
                if (playing) pause();
                else resume();
                break;
            case "play":
                resume();
                break;
            case "pause":
                pause();
                break;
            case "next":
            case "previous":
                emitCommand(cmd);
                break;
            case "stop":
                release();
                emit("stopped", null);
                hideService();
                break;
            default:
                break;
        }
    }

    public void attach(BinaryMessenger messenger) {
        new MethodChannel(messenger, "quran/audio")
                .setMethodCallHandler(new MethodChannel.MethodCallHandler() {
                    @Override
                    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
                        try {
                            switch (call.method) {
                                case "play": {
                                    String source = call.argument("source");
                                    Number rate = call.argument("rate");
                                    String t = call.argument("title");
                                    String s = call.argument("subtitle");
                                    if (rate != null) speed = rate.floatValue();
                                    if (t != null) title = t;
                                    subtitle = s == null ? "" : s;
                                    play(source);
                                    result.success(null);
                                    break;
                                }
                                case "pause":
                                    pause();
                                    result.success(null);
                                    break;
                                case "resume":
                                    resume();
                                    result.success(null);
                                    break;
                                case "seek": {
                                    Number ms = call.argument("ms");
                                    if (player != null && prepared && ms != null) {
                                        player.seekTo(ms.intValue());
                                        emit(playing ? "playing" : "paused", null);
                                        updateService(playing);
                                    }
                                    result.success(null);
                                    break;
                                }
                                case "stop":
                                    release();
                                    emit("stopped", null);
                                    hideService();
                                    result.success(null);
                                    break;
                                case "setRate": {
                                    Number r = call.argument("rate");
                                    if (r != null) {
                                        speed = r.floatValue();
                                        if (playing) applySpeed();
                                    }
                                    result.success(null);
                                    break;
                                }
                                default:
                                    result.notImplemented();
                            }
                        } catch (Exception e) {
                            result.error("audio", String.valueOf(e.getMessage()), null);
                        }
                    }
                });

        new EventChannel(messenger, "quran/audio_events")
                .setStreamHandler(new EventChannel.StreamHandler() {
                    @Override
                    public void onListen(Object arguments, EventChannel.EventSink events) {
                        sink = events;
                        if (player != null && prepared) {
                            emit(playing ? "playing" : "paused", null);
                            if (playing) {
                                handler.removeCallbacks(ticker);
                                handler.postDelayed(ticker, 250);
                            }
                        }
                    }

                    @Override
                    public void onCancel(Object arguments) {
                        sink = null;
                    }
                });
    }

    private void play(String source) throws Exception {
        release();
        if (source == null || source.isEmpty()) {
            emit("error", "مصدر الصوت غير صالح");
            return;
        }
        askNotificationPermission();

        final MediaPlayer mp = new MediaPlayer();
        player = mp;
        prepared = false;
        playing = false;

        mp.setAudioAttributes(new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build());
        mp.setWakeMode(context, PowerManager.PARTIAL_WAKE_LOCK);
        mp.setDataSource(source);

        mp.setOnPreparedListener(new MediaPlayer.OnPreparedListener() {
            @Override
            public void onPrepared(MediaPlayer m) {
                if (m != player) return;
                prepared = true;
                m.start();
                playing = true;
                applySpeed();
                emit("playing", null);
                updateService(true);
                handler.removeCallbacks(ticker);
                handler.postDelayed(ticker, 250);
            }
        });
        mp.setOnCompletionListener(new MediaPlayer.OnCompletionListener() {
            @Override
            public void onCompletion(MediaPlayer m) {
                if (m != player) return;
                playing = false;
                handler.removeCallbacks(ticker);
                emit("completed", null);
                updateService(false);
            }
        });
        mp.setOnErrorListener(new MediaPlayer.OnErrorListener() {
            @Override
            public boolean onError(MediaPlayer m, int what, int extra) {
                if (m != player) return true;
                release();
                emit("error", "تعذّر تشغيل الملف (" + what + ")");
                hideService();
                return true;
            }
        });

        emit("buffering", null);
        mp.prepareAsync();
    }

    private void pause() {
        if (player != null && prepared && playing) {
            player.pause();
            playing = false;
            handler.removeCallbacks(ticker);
            emit("paused", null);
            updateService(false);
        }
    }

    private void resume() {
        if (player != null && prepared && !playing) {
            player.start();
            playing = true;
            applySpeed();
            emit("playing", null);
            updateService(true);
            handler.removeCallbacks(ticker);
            handler.postDelayed(ticker, 250);
        }
    }

    /** السرعة تُطبَّق أثناء التشغيل فقط لأن setPlaybackParams قد يشغّل المؤقَّف على بعض الأجهزة. */
    private void applySpeed() {
        if (player == null || !prepared) return;
        try {
            PlaybackParams params = player.getPlaybackParams();
            params.setSpeed(speed);
            player.setPlaybackParams(params);
        } catch (Exception ignored) {
        }
    }

    private void release() {
        handler.removeCallbacks(ticker);
        playing = false;
        prepared = false;
        if (player != null) {
            MediaPlayer old = player;
            player = null;
            try {
                old.reset();
            } catch (Exception ignored) {
            }
            old.release();
        }
    }

    // ------------------------------------------------- الخدمة والإشعار

    private void askNotificationPermission() {
        if (askedNotifications || Build.VERSION.SDK_INT < 33) return;
        askedNotifications = true;
        Activity activity = activityReference == null ? null : activityReference.get();
        if (activity != null
                && activity.checkSelfPermission("android.permission.POST_NOTIFICATIONS")
                != PackageManager.PERMISSION_GRANTED) {
            activity.requestPermissions(
                    new String[]{"android.permission.POST_NOTIFICATIONS"}, REQ_NOTIFICATIONS);
        }
    }

    private void updateService(boolean isPlaying) {
        long pos = 0;
        long duration = 0;
        if (player != null && prepared) {
            try {
                pos = player.getCurrentPosition();
                duration = player.getDuration();
            } catch (Exception ignored) {
            }
        }
        try {
            PlaybackService.update(context, title, subtitle, isPlaying, pos, duration);
        } catch (Exception ignored) {
            // فشل بدء الخدمة (قيود النظام): تستمر التلاوة بدون إشعار.
        }
    }

    private void hideService() {
        try {
            PlaybackService.hide(context);
        } catch (Exception ignored) {
        }
    }

    public void dispose() {
        release();
        hideService();
        sink = null;
        if (instance == this) instance = null;
    }

    // ----------------------------------------------------------- أحداث

    private void emitCommand(String command) {
        if (sink == null) return;
        Map<String, Object> m = new HashMap<>();
        m.put("state", "command");
        m.put("command", command);
        sink.success(m);
    }

    private void emit(String state, String message) {
        if (sink == null) return;
        Map<String, Object> m = new HashMap<>();
        m.put("state", state);
        int pos = 0;
        int dur = 0;
        if (player != null && prepared) {
            try {
                pos = player.getCurrentPosition();
                dur = player.getDuration();
            } catch (Exception ignored) {
            }
        }
        m.put("position", pos);
        m.put("duration", dur);
        if (message != null) m.put("message", message);
        sink.success(m);
    }
}
