package com.abdelhaq.quran.alkarim;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.view.WindowManager;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * قناة "quran/app": خدمات عامة للتطبيق دون إضافات خارجية.
 * keepScreenOn({on}) / exportFile({name, content}) / importFile()
 * التصدير والاستيراد عبر منتقي ملفات النظام (SAF)، فلا حاجة لإذن تخزين.
 */
final class AppBridge {
    private static final int REQ_EXPORT = 7501;
    private static final int REQ_IMPORT = 7502;
    private static final int MAX_IMPORT_BYTES = 8 * 1024 * 1024;

    private final Activity activity;
    private MethodChannel.Result pending;
    private String pendingContent;
    private Map<String, Object> pendingWidgetAction;

    AppBridge(Activity activity) {
        this.activity = activity;
        rememberWidgetAction(activity.getIntent());
    }

    void onNewIntent(Intent intent) {
        rememberWidgetAction(intent);
    }

    private void rememberWidgetAction(Intent intent) {
        if (intent == null) return;
        String target = intent.getStringExtra("quran.widgetTarget");
        if (target == null || target.isEmpty()) return;
        Map<String, Object> action = new HashMap<>();
        action.put("target", target);
        pendingWidgetAction = action;
    }

    void attach(BinaryMessenger messenger) {
        new MethodChannel(messenger, "quran/app")
                .setMethodCallHandler(new MethodChannel.MethodCallHandler() {
                    @Override
                    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
                        try {
                            handle(call, result);
                        } catch (Exception e) {
                            pending = null;
                            pendingContent = null;
                            result.error("app", String.valueOf(e.getMessage()), null);
                        }
                    }
                });
    }

    private void handle(MethodCall call, MethodChannel.Result result) throws Exception {
        switch (call.method) {
            case "keepScreenOn": {
                final Boolean on = call.argument("on");
                activity.runOnUiThread(new Runnable() {
                    @Override
                    public void run() {
                        if (on != null && on) {
                            activity.getWindow()
                                    .addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                        } else {
                            activity.getWindow()
                                    .clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                        }
                    }
                });
                result.success(null);
                break;
            }
            case "exportFile": {
                if (pending != null) {
                    result.error("busy", "عملية ملفات قيد التنفيذ", null);
                    break;
                }
                String name = call.argument("name");
                pendingContent = call.argument("content");
                pending = result;
                Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("application/json")
                        .putExtra(Intent.EXTRA_TITLE, name == null ? "backup.json" : name);
                activity.startActivityForResult(i, REQ_EXPORT);
                break;
            }
            case "importFile": {
                if (pending != null) {
                    result.error("busy", "عملية ملفات قيد التنفيذ", null);
                    break;
                }
                pending = result;
                Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("*/*");
                activity.startActivityForResult(i, REQ_IMPORT);
                break;
            }
            case "consumeWidgetAction": {
                Map<String, Object> action = pendingWidgetAction;
                pendingWidgetAction = null;
                result.success(action);
                break;
            }
            case "setWidgetData": {
                String json = call.argument("json");
                WidgetHub.save(activity, json);
                result.success(null);
                break;
            }
            default:
                result.notImplemented();
        }
    }

    /** يُستدعى من MainActivity؛ يعيد true إن كانت النتيجة تخصّنا. */
    boolean onActivityResult(int requestCode, int resultCode, Intent data) {
        if (requestCode != REQ_EXPORT && requestCode != REQ_IMPORT) return false;
        MethodChannel.Result r = pending;
        String content = pendingContent;
        pending = null;
        pendingContent = null;
        if (r == null) return true;

        Uri uri = (resultCode == Activity.RESULT_OK && data != null) ? data.getData() : null;
        if (uri == null) {
            r.success(requestCode == REQ_EXPORT ? Boolean.FALSE : null);
            return true;
        }
        try {
            if (requestCode == REQ_EXPORT) {
                OutputStream os = activity.getContentResolver().openOutputStream(uri, "wt");
                if (os == null) throw new IllegalStateException("تعذّر فتح الملف للكتابة");
                try {
                    os.write((content == null ? "" : content).getBytes(StandardCharsets.UTF_8));
                    os.flush();
                } finally {
                    os.close();
                }
                r.success(Boolean.TRUE);
            } else {
                InputStream is = activity.getContentResolver().openInputStream(uri);
                if (is == null) throw new IllegalStateException("تعذّر فتح الملف للقراءة");
                ByteArrayOutputStream bos = new ByteArrayOutputStream();
                try {
                    byte[] buf = new byte[8192];
                    int n;
                    while ((n = is.read(buf)) > 0) {
                        bos.write(buf, 0, n);
                        if (bos.size() > MAX_IMPORT_BYTES) {
                            throw new IllegalStateException("الملف كبير جدًا");
                        }
                    }
                } finally {
                    is.close();
                }
                r.success(new String(bos.toByteArray(), StandardCharsets.UTF_8));
            }
        } catch (Exception e) {
            r.error("file", String.valueOf(e.getMessage()), null);
        }
        return true;
    }
}
