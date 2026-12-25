package com.abdelhaq.quran.alkarim;

import android.Manifest;
import android.app.Activity;
import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * قناة "quran/adhan": جدولة تنبيهات الأذان والتذكير وأذوناتها وإعداداتها.
 * schedule({items:[{time,title,body,kind,when}]}) / cancelAll / saveSettings /
 * test({kind,title,body,when}) / stop / requestNotifications / notificationsGranted /
 * canExact / openExactSettings / hasCustomSound
 */
final class AdhanBridge {
    private static final int REQ_NOTIFICATIONS = 7393;

    private final Activity activity;
    private MethodChannel.Result pendingPermission;
    private MethodChannel channel;
    private MediaPlayer preview;
    private String previewId;

    AdhanBridge(Activity activity) {
        this.activity = activity;
    }

    void attach(BinaryMessenger messenger) {
        channel = new MethodChannel(messenger, "quran/adhan");
        channel.setMethodCallHandler(new MethodChannel.MethodCallHandler() {
            @Override
            public void onMethodCall(MethodCall call, MethodChannel.Result result) {
                try {
                    handle(call, result);
                } catch (Exception e) {
                    result.error("adhan", String.valueOf(e.getMessage()), null);
                }
            }
        });
    }

    /** يوقف المعاينة الجارية. [notify]: إبلاغ Dart بأنها انتهت. */
    void stopPreview(boolean notify) {
        MediaPlayer p = preview;
        String id = previewId;
        preview = null;
        previewId = null;
        if (p != null) {
            try {
                p.setOnCompletionListener(null);
                p.setOnErrorListener(null);
                p.release();
            } catch (Exception ignored) {
            }
        }
        if (notify && id != null && channel != null) {
            channel.invokeMethod("previewEnded", id);
        }
    }

    /** يبثّ [source] (رابط أو مسار ملف) للمعاينة؛ [id] يعرّف العنصر في الواجهة. */
    private void startPreview(final String id, String source, double volume) throws Exception {
        stopPreview(true);
        final MediaPlayer p = new MediaPlayer();
        preview = p;
        previewId = id;
        p.setAudioAttributes(new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build());
        p.setDataSource(source);
        float v = (float) Math.max(0.05, Math.min(1.0, volume));
        p.setVolume(v, v);
        p.setOnPreparedListener(new MediaPlayer.OnPreparedListener() {
            @Override
            public void onPrepared(MediaPlayer mp) {
                if (preview == mp) mp.start();
            }
        });
        p.setOnCompletionListener(new MediaPlayer.OnCompletionListener() {
            @Override
            public void onCompletion(MediaPlayer mp) {
                if (preview == mp) stopPreview(true);
            }
        });
        p.setOnErrorListener(new MediaPlayer.OnErrorListener() {
            @Override
            public boolean onError(MediaPlayer mp, int what, int extra) {
                if (preview == mp) {
                    if (channel != null) channel.invokeMethod("previewFailed", id);
                    stopPreview(false);
                }
                return true;
            }
        });
        p.prepareAsync();
    }

    private void handle(MethodCall call, MethodChannel.Result result) throws Exception {
        switch (call.method) {
            case "schedule": {
                List<Map<String, Object>> items = call.argument("items");
                JSONArray arr = new JSONArray();
                if (items != null) {
                    for (Map<String, Object> m : items) {
                        JSONObject o = new JSONObject();
                        o.put("time", ((Number) m.get("time")).longValue());
                        o.put("title", String.valueOf(m.get("title")));
                        o.put("body", String.valueOf(m.get("body")));
                        Object kind = m.get("kind");
                        o.put("kind", kind == null ? AdhanScheduler.KIND_ADHAN : kind.toString());
                        Object when = m.get("when");
                        if (when instanceof Number) o.put("when", ((Number) when).longValue());
                        Object sub = m.get("sub");
                        if (sub instanceof Number) o.put("sub", ((Number) sub).intValue());
                        arr.put(o);
                    }
                }
                AdhanScheduler.scheduleAll(activity, arr);
                result.success(null);
                break;
            }
            case "cancelAll":
                AdhanScheduler.cancelAll(activity);
                result.success(null);
                break;
            case "requestNotifications":
                requestNotifications(result);
                break;
            case "notificationsGranted":
                result.success(notificationsGranted());
                break;
            case "canExact":
                result.success(AdhanScheduler.canExact(activity));
                break;
            case "openExactSettings":
                if (Build.VERSION.SDK_INT >= 31) {
                    Intent i = new Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                            Uri.parse("package:" + activity.getPackageName()));
                    activity.startActivity(i);
                }
                result.success(null);
                break;
            case "hasCustomSound":
                result.success(AdhanReceiver.hasCustomSound(activity));
                break;
            case "saveSettings": {
                Number sound = call.argument("sound");
                Number volume = call.argument("volume");
                Boolean alarm = call.argument("alarmStream");
                Boolean vibrate = call.argument("vibrate");
                Boolean reminderSound = call.argument("reminderSound");
                String voicePath = call.argument("voicePath");
                Boolean fsEnabled = call.argument("fsEnabled");
                Number fsStyle = call.argument("fsStyle");
                Boolean duaAfter = call.argument("duaAfterAdhan");
                Number duaSound = call.argument("duaSound");
                Number duaContent = call.argument("duaContent");
                Boolean repeatEnabled = call.argument("repeatEnabled");
                Number repeatMinutes = call.argument("repeatMinutes");
                Number repeatCount = call.argument("repeatCount");
                Boolean fsEffects = call.argument("fsEffects");
                AdhanSettings cur = AdhanSettings.load(activity);
                AdhanSettings.save(activity,
                        sound == null ? AdhanSettings.SOUND_FULL : sound.intValue(),
                        volume == null ? 1.0 : volume.doubleValue(),
                        alarm == null || alarm,
                        vibrate == null || vibrate,
                        reminderSound == null || reminderSound,
                        voicePath,
                        fsEnabled == null ? cur.fsEnabled : fsEnabled,
                        fsStyle == null ? cur.fsStyle : fsStyle.intValue(),
                        duaAfter == null ? cur.duaAfterAdhan : duaAfter,
                        duaSound == null ? cur.duaSound : duaSound.intValue(),
                        duaContent == null ? cur.duaContent : duaContent.intValue(),
                        repeatEnabled == null ? cur.repeatEnabled : repeatEnabled,
                        repeatMinutes == null ? cur.repeatMinutes : repeatMinutes.intValue(),
                        repeatCount == null ? cur.repeatCount : repeatCount.intValue(),
                        fsEffects == null ? cur.fsEffects : fsEffects);
                result.success(null);
                break;
            }
            case "preview": {
                String id = call.argument("id");
                String source = call.argument("source");
                Number vol = call.argument("volume");
                if (id == null || source == null) {
                    result.error("adhan", "missing args", null);
                    break;
                }
                startPreview(id, source, vol == null ? 1.0 : vol.doubleValue());
                result.success(null);
                break;
            }
            case "stopPreview":
                stopPreview(false);
                result.success(null);
                break;
            case "stop":
                AdhanReceiver.stopPlayback(activity);
                result.success(null);
                break;
            case "test": {
                // kind: adhan | reminder | note؛ النصوص تأتي من Dart ليظهر الإشعار كما سيظهر فعلًا.
                String kind = call.argument("kind");
                String title = call.argument("title");
                String body = call.argument("body");
                Number whenArg = call.argument("when");
                long when = whenArg == null ? System.currentTimeMillis() : whenArg.longValue();
                if ("note".equals(kind)) {
                    AdhanReceiver.showNote(activity, 997,
                            title == null ? "تذكير" : title,
                            body == null ? "" : body, when);
                } else if ("reminder".equals(kind)) {
                    AdhanReceiver.showReminder(activity, 998,
                            title == null ? "تذكير قبل الأذان" : title,
                            body == null ? "" : body, when);
                } else {
                    String t = title == null ? "تجربة تنبيه الأذان" : title;
                    String b = body == null ? "هكذا سيظهر تنبيه وقت الصلاة" : body;
                    AdhanReceiver.fire(activity, 999, t, b, when);
                    // الاختبار: افتح المشهد مباشرة (قد لا يظهر ملء الشاشة والتطبيق في المقدمة).
                    AdhanSettings s = AdhanSettings.load(activity);
                    if (s.fsEnabled) {
                        activity.startActivity(new Intent(activity, AdhanLockScreenActivity.class)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK
                                        | Intent.FLAG_ACTIVITY_CLEAR_TOP
                                        | Intent.FLAG_ACTIVITY_SINGLE_TOP)
                                .putExtra("title", t)
                                .putExtra("body", b)
                                .putExtra("test", true));
                    }
                }
                result.success(null);
                break;
            }
            default:
                result.notImplemented();
        }
    }

    private boolean notificationsGranted() {
        NotificationManager nm = (NotificationManager)
                activity.getSystemService(Context.NOTIFICATION_SERVICE);
        return nm != null && nm.areNotificationsEnabled();
    }

    private void requestNotifications(MethodChannel.Result result) {
        if (notificationsGranted()) {
            result.success(true);
            return;
        }
        if (Build.VERSION.SDK_INT >= 33 && pendingPermission == null) {
            pendingPermission = result;
            activity.requestPermissions(
                    new String[]{Manifest.permission.POST_NOTIFICATIONS}, REQ_NOTIFICATIONS);
        } else {
            // أُغلقت من إعدادات النظام أو طلب جارٍ: لا يمكن السؤال مجددًا من هنا.
            result.success(false);
        }
    }

    /** يُستدعى من MainActivity.onRequestPermissionsResult. */
    void onPermissionsResult(int requestCode, int[] grantResults) {
        if (requestCode != REQ_NOTIFICATIONS || pendingPermission == null) return;
        MethodChannel.Result r = pendingPermission;
        pendingPermission = null;
        boolean ok = grantResults.length > 0
                && grantResults[0] == PackageManager.PERMISSION_GRANTED;
        r.success(ok && notificationsGranted());
    }
}
