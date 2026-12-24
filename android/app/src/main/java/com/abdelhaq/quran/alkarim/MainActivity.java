package com.abdelhaq.quran.alkarim;

import android.Manifest;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.hardware.GeomagneticField;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;

import java.util.HashMap;
import java.util.Map;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Activity التطبيق. يضيف قناتين أصليتين دون أي إضافة خارجية:
 * - "quran/location": جلب الموقع الحالي من نظام تحديد المواقع.
 * - "quran/compass": بث اتجاه الجهاز (بالنسبة للشمال الحقيقي) من الحسّاسات.
 */
public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "quran/location";
    private static final String COMPASS_CHANNEL = "quran/compass";
    private static final int REQ_LOCATION = 7391;
    private static final long TIMEOUT_MS = 15000;
    private static final long FRESH_MS = 10 * 60 * 1000;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private QuranAudio audio;
    private AdhanBridge adhan;
    private AppBridge app;
    private MethodChannel.Result pending;
    private LocationListener listener;
    private Location fallback;
    private Runnable timeout;

    // --- البوصلة ---
    private SensorManager sensorManager;
    private SensorEventListener compassListener;
    private EventChannel.EventSink compassSink;
    private float declination = 0f;
    private final float[] rotation = new float[9];
    private final float[] remapped = new float[9];
    private final float[] orientation = new float[3];
    private float[] gravity;
    private float[] geomagnetic;
    private double sinAvg = 0;
    private double cosAvg = 0;
    private boolean hasAvg = false;
    private int sensorAccuracy = SensorManager.SENSOR_STATUS_ACCURACY_HIGH;
    private long lastSent = 0;

    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        audio = QuranAudio.getOrCreate(this);
        audio.attach(flutterEngine.getDartExecutor().getBinaryMessenger());

        adhan = new AdhanBridge(this);
        adhan.attach(flutterEngine.getDartExecutor().getBinaryMessenger());

        app = new AppBridge(this);
        app.attach(flutterEngine.getDartExecutor().getBinaryMessenger());

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "quran/app_platform")
                .setMethodCallHandler(new MethodChannel.MethodCallHandler() {
                    @Override
                    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
                        if ("getLauncherIcon".equals(call.method)) {
                            String id = getSharedPreferences("app_platform", MODE_PRIVATE)
                                    .getString("launcherIcon", "green");
                            result.success(id);
                            return;
                        }
                        if ("setLauncherIcon".equals(call.method)) {
                            String id = call.argument("id");
                            String[] ids = {"green", "blue", "violet", "teal"};
                            String[] aliases = {
                                    ".LauncherIconGreen", ".LauncherIconBlue",
                                    ".LauncherIconViolet", ".LauncherIconTeal"
                            };
                            int selected = -1;
                            for (int i = 0; i < ids.length; i++) {
                                if (ids[i].equals(id)) selected = i;
                            }
                            if (selected < 0) {
                                result.error("invalid_icon", "معرّف الأيقونة غير صالح", null);
                                return;
                            }
                            try {
                                PackageManager pm = getPackageManager();
                                ComponentName chosen = new ComponentName(
                                        MainActivity.this, getPackageName() + aliases[selected]);
                                pm.setComponentEnabledSetting(chosen,
                                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                                        PackageManager.DONT_KILL_APP);
                                for (int i = 0; i < aliases.length; i++) {
                                    if (i == selected) continue;
                                    ComponentName other = new ComponentName(
                                            MainActivity.this, getPackageName() + aliases[i]);
                                    pm.setComponentEnabledSetting(other,
                                            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                            PackageManager.DONT_KILL_APP);
                                }
                                getSharedPreferences("app_platform", MODE_PRIVATE).edit()
                                        .putString("launcherIcon", id).apply();
                                result.success(true);
                            } catch (Exception e) {
                                result.error("icon_error", "تعذّر تغيير أيقونة التطبيق", null);
                            }
                            return;
                        }
                        if ("openExternal".equals(call.method)) {
                            String raw = call.argument("url");
                            if (raw == null) {
                                result.error("invalid_url", "الرابط غير صالح", null);
                                return;
                            }
                            Uri uri = Uri.parse(raw);
                            String host = uri.getHost();
                            String path = uri.getPath();
                            boolean allowed = "https".equals(uri.getScheme())
                                    && (("www.facebook.com".equals(host)
                                            && "/nwr.ly.nwr.981889".equals(path))
                                        || ("wa.me".equals(host)
                                            && path != null
                                            && path.startsWith("/212722287867")));
                            if (!allowed) {
                                result.error("blocked_url", "هذا الرابط غير مسموح", null);
                                return;
                            }
                            try {
                                startActivity(new Intent(Intent.ACTION_VIEW, uri));
                                result.success(true);
                            } catch (android.content.ActivityNotFoundException e) {
                                result.success(false);
                            } catch (Exception e) {
                                result.success(false);
                            }
                            return;
                        }
                        result.notImplemented();
                    }
                });

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler(new MethodChannel.MethodCallHandler() {
                    @Override
                    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
                        if (!"getLocation".equals(call.method)) {
                            result.notImplemented();
                            return;
                        }
                        if (pending != null) {
                            result.error("busy", "طلب موقع قيد التنفيذ", null);
                            return;
                        }
                        pending = result;
                        if (hasPermission()) {
                            fetch();
                        } else {
                            requestPermissions(new String[]{
                                    Manifest.permission.ACCESS_FINE_LOCATION,
                                    Manifest.permission.ACCESS_COARSE_LOCATION
                            }, REQ_LOCATION);
                        }
                    }
                });

        new EventChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), COMPASS_CHANNEL)
                .setStreamHandler(new EventChannel.StreamHandler() {
                    @Override
                    public void onListen(Object arguments, EventChannel.EventSink events) {
                        startCompass(arguments, events);
                    }

                    @Override
                    public void onCancel(Object arguments) {
                        stopCompass();
                    }
                });
    }

    // ------------------------------------------------------------ البوصلة

    private void startCompass(Object arguments, EventChannel.EventSink events) {
        stopCompass();
        sensorManager = (SensorManager) getSystemService(Context.SENSOR_SERVICE);
        if (sensorManager == null) {
            events.error("unsupported", "لا تتوفر حسّاسات في هذا الجهاز", null);
            return;
        }

        // الانحراف المغناطيسي لتحويل الشمال المغناطيسي إلى الحقيقي.
        declination = 0f;
        if (arguments instanceof Map) {
            Object la = ((Map<?, ?>) arguments).get("lat");
            Object ln = ((Map<?, ?>) arguments).get("lng");
            if (la instanceof Number && ln instanceof Number) {
                GeomagneticField field = new GeomagneticField(
                        ((Number) la).floatValue(), ((Number) ln).floatValue(), 0f,
                        System.currentTimeMillis());
                declination = field.getDeclination();
            }
        }

        Sensor rot = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR);
        Sensor acc = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
        Sensor mag = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD);
        if (rot == null && (acc == null || mag == null)) {
            events.error("unsupported", "لا يتوفر حسّاس البوصلة في هذا الجهاز", null);
            return;
        }

        compassSink = events;
        hasAvg = false;
        gravity = null;
        geomagnetic = null;
        compassListener = new SensorEventListener() {
            @Override
            public void onSensorChanged(SensorEvent e) {
                int type = e.sensor.getType();
                if (type == Sensor.TYPE_ROTATION_VECTOR) {
                    SensorManager.getRotationMatrixFromVector(rotation, e.values);
                    publish(rotation);
                } else if (type == Sensor.TYPE_ACCELEROMETER) {
                    gravity = e.values.clone();
                    tryClassic();
                } else if (type == Sensor.TYPE_MAGNETIC_FIELD) {
                    geomagnetic = e.values.clone();
                    tryClassic();
                }
            }

            @Override
            public void onAccuracyChanged(Sensor sensor, int accuracy) {
                sensorAccuracy = accuracy;
            }
        };

        if (rot != null) {
            sensorManager.registerListener(compassListener, rot, SensorManager.SENSOR_DELAY_GAME);
        } else {
            sensorManager.registerListener(compassListener, acc, SensorManager.SENSOR_DELAY_GAME);
            sensorManager.registerListener(compassListener, mag, SensorManager.SENSOR_DELAY_GAME);
        }
    }

    private void tryClassic() {
        if (gravity != null && geomagnetic != null
                && SensorManager.getRotationMatrix(rotation, null, gravity, geomagnetic)) {
            publish(rotation);
        }
    }

    private void publish(float[] r) {
        if (compassSink == null) return;
        long now = SystemClock.elapsedRealtime();
        if (now - lastSent < 40) return;

        SensorManager.getOrientation(r, orientation);
        double pitchDeg = Math.toDegrees(orientation[1]);
        float azimuth = orientation[0];
        // الهاتف قائم (شاشة نحو الوجه): نحسب اتجاه الجهة الخلفية بدل الحافة العلوية.
        if (Math.abs(pitchDeg) > 50) {
            SensorManager.remapCoordinateSystem(r, SensorManager.AXIS_X, SensorManager.AXIS_Z, remapped);
            SensorManager.getOrientation(remapped, orientation);
            azimuth = orientation[0];
        }

        double rad = azimuth + Math.toRadians(declination);
        // تنعيم القراءة على مركّبات الجيب وجيب التمام لتفادي القفز عند 0/360.
        if (!hasAvg) {
            sinAvg = Math.sin(rad);
            cosAvg = Math.cos(rad);
            hasAvg = true;
        } else {
            sinAvg = sinAvg * 0.8 + Math.sin(rad) * 0.2;
            cosAvg = cosAvg * 0.8 + Math.cos(rad) * 0.2;
        }
        double deg = (Math.toDegrees(Math.atan2(sinAvg, cosAvg)) + 360.0) % 360.0;

        lastSent = now;
        Map<String, Object> m = new HashMap<>();
        m.put("heading", deg);
        m.put("accuracy", sensorAccuracy);
        compassSink.success(m);
    }

    private void stopCompass() {
        if (sensorManager != null && compassListener != null) {
            sensorManager.unregisterListener(compassListener);
        }
        compassListener = null;
        compassSink = null;
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, android.content.Intent data) {
        if (app != null && app.onActivityResult(requestCode, resultCode, data)) return;
        super.onActivityResult(requestCode, resultCode, data);
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        if (app != null) app.onNewIntent(intent);
    }

    @Override
    protected void onDestroy() {
        stopCompass();
        if (audio != null) audio.detach();
        super.onDestroy();
    }

    // ------------------------------------------------------------- الموقع

    private boolean hasPermission() {
        return checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION)
                == PackageManager.PERMISSION_GRANTED
                || checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)
                == PackageManager.PERMISSION_GRANTED;
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (adhan != null) adhan.onPermissionsResult(requestCode, grantResults);
        if (requestCode != REQ_LOCATION || pending == null) return;
        if (hasPermission()) {
            fetch();
        } else {
            fail("denied", "لم يُمنح إذن الموقع");
        }
    }

    private void fetch() {
        LocationManager lm = (LocationManager) getSystemService(Context.LOCATION_SERVICE);
        if (lm == null) {
            fail("unsupported", "خدمة الموقع غير متاحة");
            return;
        }
        boolean net = lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER);
        boolean gps = lm.isProviderEnabled(LocationManager.GPS_PROVIDER);
        if (!net && !gps) {
            fail("disabled", "خدمة الموقع (GPS) مغلقة");
            return;
        }

        try {
            Location best = null;
            for (String p : lm.getProviders(true)) {
                Location l = lm.getLastKnownLocation(p);
                if (l != null && (best == null || l.getTime() > best.getTime())) best = l;
            }
            if (best != null && System.currentTimeMillis() - best.getTime() < FRESH_MS) {
                success(best);
                return;
            }
            fallback = best;

            String provider = net ? LocationManager.NETWORK_PROVIDER : LocationManager.GPS_PROVIDER;
            final LocationManager manager = lm;
            listener = new LocationListener() {
                @Override
                public void onLocationChanged(Location location) {
                    stopUpdates(manager);
                    success(location);
                }

                @Override
                public void onStatusChanged(String provider, int status, Bundle extras) {
                }

                @Override
                public void onProviderEnabled(String provider) {
                }

                @Override
                public void onProviderDisabled(String provider) {
                }
            };
            manager.requestSingleUpdate(provider, listener, Looper.getMainLooper());

            timeout = new Runnable() {
                @Override
                public void run() {
                    stopUpdates(manager);
                    if (fallback != null) {
                        success(fallback);
                    } else {
                        fail("timeout", "تعذّر تحديد الموقع في الوقت المحدد");
                    }
                }
            };
            handler.postDelayed(timeout, TIMEOUT_MS);
        } catch (SecurityException e) {
            fail("denied", "لم يُمنح إذن الموقع");
        } catch (Exception e) {
            fail("error", String.valueOf(e.getMessage()));
        }
    }

    private void stopUpdates(LocationManager lm) {
        if (timeout != null) {
            handler.removeCallbacks(timeout);
            timeout = null;
        }
        if (listener != null) {
            try {
                lm.removeUpdates(listener);
            } catch (Exception ignored) {
            }
            listener = null;
        }
    }

    private void success(Location l) {
        MethodChannel.Result r = pending;
        pending = null;
        fallback = null;
        if (r == null) return;
        Map<String, Object> m = new HashMap<>();
        m.put("lat", l.getLatitude());
        m.put("lng", l.getLongitude());
        m.put("accuracy", (double) l.getAccuracy());
        r.success(m);
    }

    private void fail(String code, String message) {
        MethodChannel.Result r = pending;
        pending = null;
        fallback = null;
        if (r != null) r.error(code, message, null);
    }
}
