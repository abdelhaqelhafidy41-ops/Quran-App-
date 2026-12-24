package com.abdelhaq.quran.alkarim;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.Icon;
import android.media.MediaMetadata;
import android.media.session.MediaSession;
import android.media.session.PlaybackState;
import android.os.Build;
import android.os.IBinder;

/**
 * خدمة أمامية لتبقي التلاوة تعمل عند إغلاق الشاشة أو الخروج من التطبيق،
 * وتعرض إشعار تحكم (السابق/تشغيل-إيقاف/التالي/إيقاف) وجلسة وسائط
 * لأزرار السماعات وشاشة القفل. المشغّل نفسه في {@link QuranAudio}.
 */
public class PlaybackService extends Service {
    static final String ACTION_UPDATE = "com.abdelhaq.quran.alkarim.UPDATE";
    static final String ACTION_TOGGLE = "com.abdelhaq.quran.alkarim.TOGGLE";
    static final String ACTION_NEXT = "com.abdelhaq.quran.alkarim.NEXT";
    static final String ACTION_PREV = "com.abdelhaq.quran.alkarim.PREV";
    static final String ACTION_STOP = "com.abdelhaq.quran.alkarim.STOP";

    private static final String CHANNEL_ID = "quran_playback";
    private static final int NOTIFICATION_ID = 4217;

    private static boolean running = false;

    private NotificationManager notificationManager;
    private MediaSession session;
    private Bitmap appArtwork;
    private String appArtworkId;

    /** يعرض أو يحدّث الإشعار. يُستدعى من QuranAudio. */
    static void update(Context c, String title, String subtitle, boolean playing,
                       long positionMs, long durationMs) {
        Intent i = new Intent(c, PlaybackService.class)
                .setAction(ACTION_UPDATE)
                .putExtra("title", title)
                .putExtra("subtitle", subtitle)
                .putExtra("playing", playing)
                .putExtra("position", positionMs)
                .putExtra("duration", durationMs);
        if (running) {
            c.startService(i);
        } else {
            c.startForegroundService(i);
        }
    }

    static void hide(Context c) {
        c.stopService(new Intent(c, PlaybackService.class));
    }

    @Override
    public void onCreate() {
        super.onCreate();
        running = true;
        notificationManager = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        NotificationChannel channel = new NotificationChannel(
                CHANNEL_ID, "تشغيل التلاوة", NotificationManager.IMPORTANCE_LOW);
        channel.setDescription("إشعار التحكم بتلاوة القرآن الكريم");
        channel.setShowBadge(false);
        notificationManager.createNotificationChannel(channel);

        session = new MediaSession(this, "QuranAudio");
        session.setCallback(new MediaSession.Callback() {
            @Override
            public void onPlay() {
                QuranAudio.handleCommand("play");
            }

            @Override
            public void onPause() {
                QuranAudio.handleCommand("pause");
            }

            @Override
            public void onSkipToNext() {
                QuranAudio.handleCommand("next");
            }

            @Override
            public void onSkipToPrevious() {
                QuranAudio.handleCommand("previous");
            }

            @Override
            public void onSeekTo(long positionMs) {
                QuranAudio.handleSeekTo(positionMs);
            }

            @Override
            public void onStop() {
                QuranAudio.handleCommand("stop");
            }
        });
        session.setActive(true);
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent == null ? null : intent.getAction();
        if (action == null) {
            // أُعيد تشغيل الخدمة دون أوامر: لا شيء للعرض.
            stopSelf();
            return START_NOT_STICKY;
        }
        switch (action) {
            case ACTION_UPDATE: {
                String title = intent.getStringExtra("title");
                String subtitle = intent.getStringExtra("subtitle");
                boolean playing = intent.getBooleanExtra("playing", true);
                long position = intent.getLongExtra("position", 0L);
                long duration = intent.getLongExtra("duration", 0L);
                show(title == null ? "القرآن الكريم" : title,
                        subtitle == null ? "" : subtitle, playing, position, duration);
                break;
            }
            case ACTION_TOGGLE:
                QuranAudio.handleCommand("toggle");
                break;
            case ACTION_NEXT:
                QuranAudio.handleCommand("next");
                break;
            case ACTION_PREV:
                QuranAudio.handleCommand("previous");
                break;
            case ACTION_STOP:
                QuranAudio.handleCommand("stop");
                break;
            default:
                break;
        }
        return START_NOT_STICKY;
    }

    private void show(String title, String subtitle, boolean playing,
                      long positionMs, long durationMs) {
        // حالة الجلسة والبيانات الوصفية (لشاشة القفل والسماعات).
        long actions = PlaybackState.ACTION_PLAY | PlaybackState.ACTION_PAUSE
                | PlaybackState.ACTION_PLAY_PAUSE | PlaybackState.ACTION_SKIP_TO_NEXT
                | PlaybackState.ACTION_SKIP_TO_PREVIOUS | PlaybackState.ACTION_STOP
                | PlaybackState.ACTION_SEEK_TO;
        session.setPlaybackState(new PlaybackState.Builder()
                .setActions(actions)
                .setState(playing ? PlaybackState.STATE_PLAYING : PlaybackState.STATE_PAUSED,
                        positionMs, playing ? 1f : 0f)
                .build());
        MediaMetadata.Builder metadata = new MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, title)
                .putString(MediaMetadata.METADATA_KEY_ARTIST, subtitle)
                .putLong(MediaMetadata.METADATA_KEY_DURATION, Math.max(0L, durationMs));
        Bitmap artwork = appArtwork();
        if (artwork != null) {
            metadata.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, artwork)
                    .putBitmap(MediaMetadata.METADATA_KEY_ART, artwork)
                    .putBitmap(MediaMetadata.METADATA_KEY_DISPLAY_ICON, artwork);
        }
        session.setMetadata(metadata.build());

        Notification n = buildNotification(title, subtitle, playing);
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(NOTIFICATION_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK);
        } else {
            startForeground(NOTIFICATION_ID, n);
        }
        if (!playing) {
            // عند الإيقاف المؤقت يمكن للمستخدم إزالة الإشعار بالتمرير.
            stopForeground(Service.STOP_FOREGROUND_DETACH);
            notificationManager.notify(NOTIFICATION_ID, n);
        }
    }

    private Notification buildNotification(String title, String subtitle, boolean playing) {
        Notification.Action prev = action(android.R.drawable.ic_media_previous,
                "السابقة", ACTION_PREV, 1);
        Notification.Action toggle = action(
                playing ? android.R.drawable.ic_media_pause : android.R.drawable.ic_media_play,
                playing ? "إيقاف مؤقت" : "تشغيل", ACTION_TOGGLE, 2);
        Notification.Action next = action(android.R.drawable.ic_media_next,
                "التالية", ACTION_NEXT, 3);
        Notification.Action close = action(android.R.drawable.ic_menu_close_clear_cancel,
                "إيقاف", ACTION_STOP, 4);

        Notification.MediaStyle style = new Notification.MediaStyle()
                .setShowActionsInCompactView(0, 1, 2);
        if (session != null) style.setMediaSession(session.getSessionToken());

        Intent launch = getPackageManager().getLaunchIntentForPackage(getPackageName());
        PendingIntent open = PendingIntent.getActivity(this, 0, launch,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);

        return new Notification.Builder(this, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_quran)
                .setLargeIcon(appArtwork())
                .setContentTitle(title)
                .setContentText(subtitle)
                .setContentIntent(open)
                .setOnlyAlertOnce(true)
                .setShowWhen(false)
                .setOngoing(playing)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .addAction(prev)
                .addAction(toggle)
                .addAction(next)
                .addAction(close)
                .setStyle(style)
                .build();
    }

    private Bitmap appArtwork() {
        String selected = getSharedPreferences("app_platform", Context.MODE_PRIVATE)
                .getString("launcherIcon", "green");
        if (appArtwork != null && selected.equals(appArtworkId)) return appArtwork;

        int resource = R.drawable.launcher_green;
        if ("blue".equals(selected)) resource = R.drawable.launcher_blue;
        else if ("violet".equals(selected)) resource = R.drawable.launcher_violet;
        else if ("teal".equals(selected)) resource = R.drawable.launcher_teal;

        Drawable drawable = getDrawable(resource);
        if (drawable == null) return null;
        int size = 256;
        Bitmap bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(bitmap);
        drawable.setBounds(0, 0, size, size);
        drawable.draw(canvas);
        appArtwork = bitmap;
        appArtworkId = selected;
        return bitmap;
    }

    private Notification.Action action(int icon, String label, String action, int requestCode) {
        Intent i = new Intent(this, PlaybackService.class).setAction(action);
        PendingIntent pi = PendingIntent.getService(this, requestCode, i,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        return new Notification.Action.Builder(Icon.createWithResource(this, icon), label, pi)
                .build();
    }

    @Override
    public void onTaskRemoved(Intent rootIntent) {
        // حذف بطاقة التطبيق من المهام الأخيرة لا يعني طلب إيقاف التلاوة.
        // تبقى الخدمة الأمامية نشطة حتى يضغط المستخدم «إيقاف» من الإشعار.
        super.onTaskRemoved(rootIntent);
    }

    @Override
    public void onDestroy() {
        running = false;
        if (notificationManager != null) notificationManager.cancel(NOTIFICATION_ID);
        if (session != null) {
            session.setActive(false);
            session.release();
            session = null;
        }
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
